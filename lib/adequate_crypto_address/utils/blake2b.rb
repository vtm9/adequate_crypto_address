# frozen_string_literal: true

module AdequateCryptoAddress
  module Utils
    # Pure-Ruby BLAKE2b (RFC 7693) with a variable digest length, unkeyed.
    # Ruby's Digest and OpenSSL only expose the fixed 64-byte BLAKE2b-512,
    # whose output is not a prefix of shorter BLAKE2b digests.
    module Blake2b
      MASK = 0xffffffffffffffff
      IV = [
        0x6a09e667f3bcc908, 0xbb67ae8584caa73b, 0x3c6ef372fe94f82b, 0xa54ff53a5f1d36f1,
        0x510e527fade682d1, 0x9b05688c2b3e6c1f, 0x1f83d9abfb41bd6b, 0x5be0cd19137e2179
      ].freeze
      SIGMA = [
        [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
        [14, 10, 4, 8, 9, 15, 13, 6, 1, 12, 0, 2, 11, 7, 5, 3],
        [11, 8, 12, 0, 5, 2, 15, 13, 10, 14, 3, 6, 7, 1, 9, 4],
        [7, 9, 3, 1, 13, 12, 11, 14, 2, 6, 5, 10, 4, 0, 15, 8],
        [9, 0, 5, 7, 2, 4, 10, 15, 14, 1, 11, 12, 6, 8, 3, 13],
        [2, 12, 6, 10, 0, 11, 8, 3, 4, 13, 7, 5, 15, 14, 1, 9],
        [12, 5, 1, 15, 14, 13, 4, 10, 0, 7, 6, 3, 9, 2, 8, 11],
        [13, 11, 7, 14, 12, 1, 3, 9, 5, 0, 15, 4, 8, 6, 2, 10],
        [6, 15, 14, 9, 11, 3, 0, 8, 12, 2, 13, 7, 1, 4, 10, 5],
        [10, 2, 8, 4, 7, 6, 1, 5, 15, 11, 9, 14, 3, 12, 13, 0]
      ].freeze

      # The (a, b, c, d) words of the state each G call mixes: four columns, then four diagonals.
      MIX_INDICES = [
        [0, 4, 8, 12], [1, 5, 9, 13], [2, 6, 10, 14], [3, 7, 11, 15],
        [0, 5, 10, 15], [1, 6, 11, 12], [2, 7, 8, 13], [3, 4, 9, 14]
      ].freeze
      ROTATIONS = [32, 24, 16, 63].freeze

      module_function

      def digest(data, size)
        raise ArgumentError, 'digest size must be 1..64' unless (1..64).cover?(size)

        bytes = data.b
        count = [(bytes.bytesize + 127) / 128, 1].max
        state = IV.dup
        state[0] ^= 0x01010000 ^ size
        count.times { |index| compress(state, bytes, index, index == count - 1) }
        state.pack('Q<8').byteslice(0, size)
      end

      def compress(state, bytes, index, last)
        words = block_words(bytes, index)
        work = start_work(state, last ? bytes.bytesize : (index + 1) * 128, last)
        12.times { |round| mix_round(work, words, SIGMA[round % 10]) }
        8.times { |i| state[i] ^= work[i] ^ work[i + 8] }
      end

      def block_words(bytes, index)
        (bytes.byteslice(index * 128, 128) || '').ljust(128, "\0").unpack('Q<16')
      end

      def start_work(state, counter, last)
        work = state + IV
        work[12] ^= counter & MASK
        work[13] ^= (counter >> 64) & MASK
        work[14] ^= MASK if last
        work
      end

      def mix_round(work, words, order)
        MIX_INDICES.each_with_index do |indices, step|
          pair = words.values_at(*order[2 * step, 2])
          values = quarter(work.values_at(*indices), pair[0], ROTATIONS[0, 2])
          indices.zip(quarter(values, pair[1], ROTATIONS[2, 2])) { |slot, value| work[slot] = value }
        end
      end

      # Half of the G function of RFC 7693, section 3.1, on the four words (a, b, c, d).
      def quarter((va, vb, vc, vd), word, (first, second))
        va = (va + vb + word) & MASK
        vd = rotate(vd ^ va, first)
        vc = (vc + vd) & MASK
        vb = rotate(vb ^ vc, second)
        [va, vb, vc, vd]
      end

      def rotate(value, bits)
        ((value >> bits) | (value << (64 - bits))) & MASK
      end
    end
  end
end
