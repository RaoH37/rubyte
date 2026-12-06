# frozen_string_literal: true

require_relative 'test_helper'

class TestKernelRequire < Minitest::Test
  def setup
    super
    @package_path = generate(fixture_path('dog.rb'))
    $LOAD_PATH.unshift(@package_path)
  end

  def test_pack_paths_with_extensions
    assert_equal ['animal.rbyte'], pack_paths_with_extensions('animal')
    assert_equal ['animal.rbyte'], pack_paths_with_extensions('animal.rbyte')
  end

  def test_resolve_pack_path
    assert_equal File.join(@package_path, 'animal.rbyte'), resolve_pack_path('animal')
    assert_equal File.join(@package_path, 'animal.rbyte'), resolve_pack_path('animal.rbyte')
  end

  def test_resolve_pack_path_follows_load_path_order
    shadow_path = write_file('shadow/animal.rbyte', '')
    $LOAD_PATH.unshift(File.dirname(shadow_path))

    assert_equal shadow_path, resolve_pack_path('animal')
  end

  def test_resolve_pack_path_unknown
    assert_nil resolve_pack_path('unknown')
  end

  def test_require_pack_loads_file
    require_pack('animal')

    assert defined?(Animal)
    assert_includes loaded_packs, File.join(@package_path, 'animal.rbyte')
  end

  def test_require_pack_accepts_pathname
    require_pack(Pathname.new('animal'))

    assert defined?(Animal)
  end

  def test_require_pack_loads_only_once
    assert require_pack('animal')
    Object.send(:remove_const, :Animal)
    refute require_pack('animal')

    refute defined?(Animal)
  end

  def test_require_pack_unknown_raises_load_error
    assert_raises(LoadError) { require_pack('unknown') }
    assert_empty loaded_packs
  end
end
