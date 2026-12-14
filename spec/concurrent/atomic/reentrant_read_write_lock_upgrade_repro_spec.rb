require 'concurrent/atomic/reentrant_read_write_lock'

RSpec.describe Concurrent::ReentrantReadWriteLock do
  describe 'upgrading re-entrant read locks to a write lock' do
    it 'does not grant try_write_lock while another thread holds a read lock' do
      lock = described_class.new
      lock.acquire_read_lock
      lock.acquire_read_lock

      other_locked = Queue.new
      release_other = Queue.new
      other = Thread.new do
        lock.acquire_read_lock
        other_locked << true
        release_other.pop
        lock.release_read_lock
      end
      other_locked.pop

      begin
        expect(lock.try_write_lock).to be false
      ensure
        release_other << true
        other.join
        lock.release_read_lock
        lock.release_read_lock
      end
    end

    it 'does not grant acquire_write_lock while another thread holds a read lock' do
      lock = described_class.new
      r1_ready = Queue.new
      r2_ready = Queue.new
      r2_release = Queue.new
      acquired_while_reader_active = false

      upgrader = Thread.new do
        lock.acquire_read_lock
        lock.acquire_read_lock
        r1_ready << true
        r2_ready.pop
        lock.acquire_write_lock
        acquired_while_reader_active = true
        lock.release_write_lock
        lock.release_read_lock
        lock.release_read_lock
      end

      other_reader = Thread.new do
        r1_ready.pop
        lock.acquire_read_lock
        r2_ready << true
        r2_release.pop
        lock.release_read_lock
      end

      sleep 0.05
      early = acquired_while_reader_active
      r2_release << true
      other_reader.join
      upgrader.join(0.5)
      upgrader.kill if upgrader.alive?

      expect(early).to be false
    end

    it 'allows try_write_lock when current thread is the sole reader with multiple re-entrant read holds' do
      lock = described_class.new
      lock.acquire_read_lock
      lock.acquire_read_lock

      begin
        expect(lock.try_write_lock).to be true
        lock.release_write_lock
      ensure
        lock.release_read_lock
        lock.release_read_lock
      end
    end
  end
end
