package rikka.shizuku.server.api;

import android.os.IBinder;
import android.os.ParcelFileDescriptor;
import android.os.RemoteException;

import java.io.IOException;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.TimeUnit;

import moe.shizuku.server.IRemoteProcess;
import rikka.shizuku.server.util.Logger;
import rikka.shizuku.server.util.ParcelFileDescriptorUtil;

public class RemoteProcessHolder extends IRemoteProcess.Stub {

    private static final Logger LOGGER = new Logger("RemoteProcessHolder");

    // linkToDeath on the client's long-lived binder strongly references this holder (and its
    // Process + stream buffers) until the client app dies. Clients that spawn many short commands
    // and never call waitFor() piled these up until the server hit its heap limit (OOM in
    // Runtime.exec / TransferThread). Holders are unlinked as soon as the process is seen to have
    // exited, either by the client (waitFor/exitValue/alive) or by the periodic sweep below.
    private static final Set<RemoteProcessHolder> LINKED = ConcurrentHashMap.newKeySet();
    private static final long SWEEP_INTERVAL_SECONDS = 30;
    private static ScheduledExecutorService sweeper;

    private final Process process;
    private ParcelFileDescriptor in;
    private ParcelFileDescriptor out;
    private IBinder token;
    private DeathRecipient deathRecipient;

    public RemoteProcessHolder(Process process, IBinder token) {
        this.process = process;

        if (token != null) {
            try {
                DeathRecipient deathRecipient = () -> {
                    try {
                        if (alive()) {
                            destroy();
                            LOGGER.i("destroy process because the owner is dead");
                        }
                    } catch (Throwable e) {
                        LOGGER.w(e, "failed to destroy process");
                    }
                };
                token.linkToDeath(deathRecipient, 0);
                synchronized (this) {
                    this.token = token;
                    this.deathRecipient = deathRecipient;
                }
                LINKED.add(this);
                ensureSweeper();
            } catch (Throwable e) {
                LOGGER.w(e, "linkToDeath");
            }
        }
    }

    private static synchronized void ensureSweeper() {
        if (sweeper != null) return;
        sweeper = Executors.newSingleThreadScheduledExecutor(r -> {
            Thread t = new Thread(r, "RemoteProcessSweeper");
            t.setDaemon(true);
            return t;
        });
        sweeper.scheduleWithFixedDelay(() -> {
            try {
                for (RemoteProcessHolder holder : LINKED) {
                    if (holder.hasExited()) holder.unlink();
                }
            } catch (Throwable e) {
                LOGGER.w(e, "sweep");
            }
        }, SWEEP_INTERVAL_SECONDS, SWEEP_INTERVAL_SECONDS, TimeUnit.SECONDS);
    }

    private boolean hasExited() {
        try {
            process.exitValue();
            return true;
        } catch (IllegalThreadStateException e) {
            return false;
        }
    }

    private void unlink() {
        IBinder t;
        DeathRecipient r;
        synchronized (this) {
            t = token;
            r = deathRecipient;
            token = null;
            deathRecipient = null;
        }
        LINKED.remove(this);
        if (t != null && r != null) {
            try {
                t.unlinkToDeath(r, 0);
            } catch (Throwable ignored) {
            }
        }
    }

    @Override
    public ParcelFileDescriptor getOutputStream() {
        if (out == null) {
            try {
                out = ParcelFileDescriptorUtil.pipeTo(process.getOutputStream());
            } catch (IOException e) {
                throw new IllegalStateException(e);
            }
        }
        return out;
    }

    @Override
    public ParcelFileDescriptor getInputStream() {
        if (in == null) {
            try {
                in = ParcelFileDescriptorUtil.pipeFrom(process.getInputStream());
            } catch (IOException e) {
                throw new IllegalStateException(e);
            }
        }
        return in;
    }

    @Override
    public ParcelFileDescriptor getErrorStream() {
        try {
            return ParcelFileDescriptorUtil.pipeFrom(process.getErrorStream());
        } catch (IOException e) {
            throw new IllegalStateException(e);
        }
    }

    @Override
    public int waitFor() {
        try {
            int code = process.waitFor();
            unlink();
            return code;
        } catch (InterruptedException e) {
            throw new IllegalStateException(e);
        }
    }

    @Override
    public int exitValue() {
        int code = process.exitValue();
        unlink();
        return code;
    }

    @Override
    public void destroy() {
        process.destroy();
        // destroy() only asks. A command that ignores it is asked again when its owner dies, so keep
        // the link until it has really ended; the sweep drops it then.
        if (hasExited()) unlink();
    }

    @Override
    public boolean alive() throws RemoteException {
        try {
            this.exitValue();
            return false;
        } catch (IllegalThreadStateException e) {
            return true;
        }
    }

    @Override
    public boolean waitForTimeout(long timeout, String unitName) throws RemoteException {
        TimeUnit unit = TimeUnit.valueOf(unitName);
        long startTime = System.nanoTime();
        long rem = unit.toNanos(timeout);

        do {
            try {
                exitValue();
                return true;
            } catch (IllegalThreadStateException ex) {
                if (rem > 0) {
                    try {
                        Thread.sleep(
                                Math.min(TimeUnit.NANOSECONDS.toMillis(rem) + 1, 100));
                    } catch (InterruptedException e) {
                        throw new IllegalStateException();
                    }
                }
            }
            rem = unit.toNanos(timeout) - (System.nanoTime() - startTime);
        } while (rem > 0);
        return false;
    }
}
