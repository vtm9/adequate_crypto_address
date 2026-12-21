# frozen_string_literal: true

module AdequateCryptoAddress
  # Validates Nano (XNO) account addresses: the `nano_` prefix (or the legacy
  # `xrb_` prefix) followed by 60 characters of Nano's base32 alphabet, which
  # encode the 32-byte public key (52 characters, 4 leading zero bits) and a
  # 5-byte BLAKE2b checksum of that key, stored byte-reversed (8 characters).
  # Reference: https://docs.nano.org/integration-guides/the-basics/#account-public-address
  class Xno
    ALPHABET = '13456789abcdefghijkmnopqrstuwxyz'
    FORMAT = /\A(nano|xrb)_([13][13-9a-km-uw-z]{51})([13-9a-km-uw-z]{8})\z/
    CHECKSUM_LENGTH = 5

    attr_reader :address, :type

    def initialize(address)
      @address = address
      @type = detect_type
    end

    def valid?(validated_type = nil)
      return !type.nil? unless validated_type

      type == validated_type.to_sym
    end

    # :nano when valid (both prefixes name the same account), otherwise nil.
    def address_type
      type
    end

    private

    def detect_type
      match = FORMAT.match(address.to_s)
      return nil unless match

      key = decode(match[2])
      return nil if key >> 256 != 0

      public_key = [key.to_s(16).rjust(64, '0')].pack('H*')
      checksum = Utils::Blake2b.digest(public_key, CHECKSUM_LENGTH).reverse
      decode(match[3]) == checksum.unpack1('H*').to_i(16) ? :nano : nil
    end

    def decode(chars)
      chars.each_char.reduce(0) { |acc, char| (acc << 5) | ALPHABET.index(char) }
    end
  end

  Nano = Xno
end
