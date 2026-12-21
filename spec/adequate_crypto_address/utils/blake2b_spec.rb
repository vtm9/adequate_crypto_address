# frozen_string_literal: true

require 'spec_helper'

RSpec.describe AdequateCryptoAddress::Utils::Blake2b do
  def hex(data, size)
    described_class.digest(data, size).unpack1('H*')
  end

  it 'matches the RFC 7693 BLAKE2b-512 test vector for "abc"' do
    expect(hex('abc', 64)).to eq(
      'ba80a53f981c4d0d6a2797b69f12f6e94c212f14685ac4b74b12bb6fdbffa2d1' \
      '7d87c5392aab792dc252d5de4533cc9518d38aa8dbf1925ab92386edd4009923'
    )
  end

  it 'computes a 5-byte digest of the empty input' do
    expect(hex('', 5)).to eq('7d64c5272e')
  end

  it 'computes a 5-byte digest that is not a prefix of the 64-byte one' do
    expect(hex('abc', 5)).to eq('44229fc0ef')
  end

  it 'handles input longer than one 128-byte block' do
    expect(hex((0...200).map(&:chr).join, 5)).to eq('2691170854')
  end

  it 'handles input of exactly two blocks' do
    expect(hex((0...256).map(&:chr).join, 32)).to eq('39a7eb9fedc19aabc83425c6755dd90e6f9d0c804964a1f4aaeea3b9fb599835')
  end

  it 'rejects digest sizes outside 1..64' do
    expect { described_class.digest('abc', 65) }.to raise_error(ArgumentError)
  end
end
