# frozen_string_literal: true

require_relative 'test_helper'

class TestPackageInfo < Minitest::Test
  def info_path
    tmp_path(Rubyte::PackageInfo::FILE_NAME)
  end

  def test_read
    File.write(info_path, "ruby.version = 3.3.0\nrubyte.version = 1.0.0\npackage.name = x\npackage.sum = {SHA256}ab")
    info = Rubyte::PackageInfo.read(info_path)

    assert_equal '3.3.0', info.ruby_version
    assert_equal '1.0.0', info.rubyte_version
    assert_equal '{SHA256}ab', info.package_sum
  end

  def test_read_keeps_separator_inside_values
    File.write(info_path, 'package.sum = a = b')

    assert_equal 'a = b', Rubyte::PackageInfo.read(info_path).package_sum
  end

  def test_checksum_format
    write_file('a.rbyte', 'a')

    assert_match(/\A\{SHA256\}\h{64}\z/, Rubyte::PackageInfo.checksum(@tmp_dir))
  end

  def test_checksum_covers_nested_binaries_only
    write_file('a.rbyte', 'a')
    write_file('sub/b.rbyte', 'b')
    expected = "{SHA256}#{OpenSSL::Digest.hexdigest('SHA256', 'ab')}"

    assert_equal expected, Rubyte::PackageInfo.checksum(@tmp_dir)

    write_file('notes.txt', 'ignored')

    assert_equal expected, Rubyte::PackageInfo.checksum(@tmp_dir)
  end

  def test_checksum_changes_with_content
    write_file('a.rbyte', 'a')
    before = Rubyte::PackageInfo.checksum(@tmp_dir)
    write_file('a.rbyte', 'b')

    refute_equal before, Rubyte::PackageInfo.checksum(@tmp_dir)
  end

  def test_build_then_verify
    write_file('a.rbyte', 'a')
    Rubyte::PackageInfo.build('pkg', @tmp_dir)

    assert_includes File.read(info_path), 'package.name = pkg'
    assert_nil Rubyte::PackageInfo.verify!(@tmp_dir)
  end

  def test_verify_detects_added_binary
    write_file('a.rbyte', 'a')
    Rubyte::PackageInfo.build('pkg', @tmp_dir)
    write_file('evil.rbyte', 'b')

    error = assert_raises(Rubyte::Error) { Rubyte::PackageInfo.verify!(@tmp_dir) }
    assert_includes error.message, 'package checksum mismatch'
  end
end
