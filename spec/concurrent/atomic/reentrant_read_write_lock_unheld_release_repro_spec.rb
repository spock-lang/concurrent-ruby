require "concurrent/atomic/reentrant_read_write_lock"

RSpec.describe Concurrent::ReentrantReadWriteLock do
  describe 'releasing an unheld lock' do
    it 'does not corrupt lock state when release_read_lock is called without holding a read lock' do
      lock = described_class.new
      expect { lock.release_read_lock }.to raise_error(Concurrent::IllegalOperationError)

      expect(lock.acquire_read_lock).to be true
      expect(lock.release_read_lock).to be true
      expect(Thread.new { lock.try_write_lock }.value).to be true
    end

    it 'does not corrupt a held write lock when release_read_lock is called erroneously' do
      lock = described_class.new
      expect(lock.acquire_write_lock).to be true
      expect { lock.release_read_lock }.to raise_error(Concurrent::IllegalOperationError)

      expect(lock.release_write_lock).to be true
      expect(Thread.new { lock.try_read_lock }.value).to be true
    end

    it 'does not corrupt lock state when release_write_lock is called without holding a write lock' do
      lock = described_class.new
      expect { lock.release_write_lock }.to raise_error(Concurrent::IllegalOperationError)

      expect(lock.acquire_write_lock).to be true
      expect(lock.release_write_lock).to be true
      expect(Thread.new { lock.try_read_lock }.value).to be true
    end
  end
end
