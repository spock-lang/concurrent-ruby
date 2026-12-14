require "concurrent/atomic/cyclic_barrier"

RSpec.describe Concurrent::CyclicBarrier do
  describe 'when the barrier action raises an exception' do
    it 'breaks the barrier and wakes waiting threads instead of deadlocking them' do
      barrier = described_class.new(2) { raise RuntimeError, 'action failed' }

      waiter_result = :not_finished
      waiter = Thread.new do
        waiter_result = barrier.wait
      end

      sleep 0.01 until barrier.number_waiting == 1

      expect { barrier.wait }.to raise_error(RuntimeError, 'action failed')
      expect(barrier).to be_broken

      joined = waiter.join(1)
      waiter.kill if waiter.alive?
      expect(joined).not_to be_nil
      expect(waiter_result).to be false
    end
  end
end
