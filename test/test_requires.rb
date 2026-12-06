# frozen_string_literal: true

require_relative 'test_helper'

class TestRequires < Minitest::Test
  def setup
    super
    Object.const_set(:ReqTest, Module.new { def self.log = (@log ||= []) })
  end

  def teardown
    %i[ReqTest ReqTopLazy Shop].each { |name| Object.send(:remove_const, name) if Object.const_defined?(name, false) }
    super
  end

  def project(files)
    files.each { |path, content| write_file(File.join('src', path), content) }
    tmp_path('src')
  end

  def build(files, entry = 'main.rb')
    root = project(files)
    generate(entry ? File.join(root, entry) : root, package_name: 'pkg')
  end

  def run_entry(files, entry = 'main.rb')
    package_path = build(files, entry)
    assert Rubyte.load(File.join(package_path, entry.sub(/\.rb\z/, '.rbyte')))
    package_path
  end

  def mark(name)
    "ReqTest.log << :#{name}\n"
  end

  def binaries(package_path)
    Dir[File.join(package_path, '**', '*.rbyte')].map { |path| path.delete_prefix("#{package_path}/") }.sort
  end

  def test_chain_is_loaded_in_dependency_order
    run_entry(
      'main.rb' => "require_relative 'a'\n#{mark(:main)}",
      'a.rb' => "require_relative 'b'\n#{mark(:a)}",
      'b.rb' => mark(:b)
    )

    assert_equal %i[b a main], ReqTest.log
  end

  def test_diamond_dependency_is_loaded_once
    run_entry(
      'main.rb' => "require_relative 'a'\nrequire_relative 'b'\n#{mark(:main)}",
      'a.rb' => "require_relative 'c'\n#{mark(:a)}",
      'b.rb' => "require_relative 'c'\n#{mark(:b)}",
      'c.rb' => mark(:c)
    )

    assert_equal %i[c a b main], ReqTest.log
  end

  def test_circular_dependency_follows_ruby_order
    run_entry(
      'main.rb' => "require_relative 'a'\n#{mark(:main)}",
      'a.rb' => "require_relative 'b'\n#{mark(:a)}",
      'b.rb' => "require_relative 'a'\n#{mark(:b)}"
    )

    assert_equal %i[b a main], ReqTest.log
  end

  def test_require_relative_syntax_variants
    run_entry(
      'main.rb' => <<~RUBY,
        require_relative 'lib/a'
        require_relative "lib/b"
        require_relative('lib/c')
        require_relative ("lib/d")
        require_relative './lib/e'
        require_relative 'lib/f.rb'
        require_relative 'lib/sub/../g'
      RUBY
      'lib/a.rb' => mark(:a), 'lib/b.rb' => mark(:b), 'lib/c.rb' => mark(:c), 'lib/d.rb' => mark(:d),
      'lib/e.rb' => mark(:e), 'lib/f.rb' => mark(:f), 'lib/g.rb' => mark(:g)
    )

    assert_equal %i[a b c d e f g], ReqTest.log
  end

  def test_parent_directory_requires
    run_entry(
      'main.rb' => "require_relative 'app/models/user'\n",
      'app/models/user.rb' => "require_relative '../../lib/base'\nrequire_relative '../concerns/named'\n#{mark(:user)}",
      'app/concerns/named.rb' => mark(:named),
      'lib/base.rb' => mark(:base)
    )

    assert_equal %i[base named user], ReqTest.log
  end

  def test_require_is_resolved_from_project_root
    run_entry(
      'main.rb' => "require 'app/models/user'\n",
      'app/models/user.rb' => "require 'lib/base'\n#{mark(:user)}",
      'lib/base.rb' => mark(:base)
    )

    assert_equal %i[base user], ReqTest.log
  end

  def test_same_file_through_require_and_require_relative_is_loaded_once
    run_entry(
      'main.rb' => "require 'lib/a'\nrequire_relative 'lib/a'\nrequire_relative './lib/../lib/a.rb'\n",
      'lib/a.rb' => mark(:a)
    )

    assert_equal %i[a], ReqTest.log
  end

  def test_same_basename_in_different_directories
    package_path = run_entry(
      'main.rb' => "require_relative 'a/util'\nrequire_relative 'b/util'\n",
      'a/util.rb' => mark(:a_util),
      'b/util.rb' => mark(:b_util)
    )

    assert_equal %i[a_util b_util], ReqTest.log
    assert_equal %w[a/util.rbyte b/util.rbyte main.rbyte], binaries(package_path)
  end

  def test_file_names_with_dash_and_dots
    run_entry(
      'main.rb' => "require_relative 'my-lib'\nrequire_relative 'v1.2/api.client'\n",
      'my-lib.rb' => mark(:dash),
      'v1.2/api.client.rb' => mark(:dots)
    )

    assert_equal %i[dash dots], ReqTest.log
  end

  def test_conditional_requires
    run_entry(
      'main.rb' => <<~RUBY,
        require_relative 'a' if true
        require_relative 'b' unless defined?(ReqTest)
        require_relative 'c' if ReqTest.log.empty?
      RUBY
      'a.rb' => mark(:a), 'b.rb' => mark(:b), 'c.rb' => mark(:c)
    )

    assert_equal %i[a], ReqTest.log
  end

  def test_lazy_require_inside_method
    run_entry(
      'main.rb' => "#{mark(:main)}module ReqTest\n  def self.load_extra\n    require_relative 'extra'\n  end\nend\n",
      'extra.rb' => mark(:extra)
    )

    assert_equal %i[main], ReqTest.log
    ReqTest.load_extra
    assert_equal %i[main extra], ReqTest.log
  end

  def test_require_inside_nested_namespace
    run_entry(
      'main.rb' => "module ReqTest\n  class Outer\n    require_relative 'inner'\n  end\nend\n",
      'inner.rb' => "module ReqTest\n  INNER = :ok\nend\n"
    )

    assert_equal :ok, ReqTest::INNER
  end

  def test_require_return_values_match_ruby
    run_entry(
      'main.rb' => "ReqTest.log << require_relative('a')\nReqTest.log << require_relative('a')\n",
      'a.rb' => ''
    )

    assert_equal [true, false], ReqTest.log
  end

  def test_standard_library_requires_are_kept
    package_path = run_entry('main.rb' => "require 'set'\nrequire \"json\"\nReqTest.log << JSON.generate([1])\n")

    assert_equal ['[1]'], ReqTest.log
    assert_equal %w[main.rbyte], binaries(package_path)
  end

  def test_local_file_named_like_a_library_shadows_it
    run_entry(
      'main.rb' => "require 'logger'\nReqTest.log << defined?(::Logger::Formatter).nil?\n",
      'logger.rb' => mark(:local_logger)
    )

    assert_equal %i[local_logger], ReqTest.log.first(1)
  end

  def test_gem_layout_built_from_lib_directory
    package_path = build(
      {
        'lib/mygem.rb' => "require 'mygem/version'\nrequire 'mygem/client'\n#{mark(:mygem)}",
        'lib/mygem/version.rb' => mark(:version),
        'lib/mygem/client.rb' => "require_relative 'errors'\n#{mark(:client)}",
        'lib/mygem/errors.rb' => mark(:errors)
      },
      'lib'
    )

    assert Rubyte.load(package_path)
    assert_equal %i[errors client mygem version].sort, ReqTest.log.sort
    assert_equal 4, ReqTest.log.size
  end

  def test_whole_package_load_runs_each_file_once
    package_path = build(
      {
        'main.rb' => "require_relative 'a'\nrequire_relative 'b'\n#{mark(:main)}",
        'a.rb' => "require_relative 'b'\n#{mark(:a)}",
        'b.rb' => mark(:b)
      }
    )

    assert Rubyte.load(package_path)
    assert_equal %i[a b main], ReqTest.log.sort
  end

  def test_two_requires_on_the_same_line
    run_entry(
      'main.rb' => "require_relative 'a'; require_relative 'b'\n",
      'a.rb' => mark(:a), 'b.rb' => mark(:b)
    )

    assert_equal %i[a b], ReqTest.log
  end

  def test_commented_require_is_not_packaged
    package_path = run_entry(
      'main.rb' => "# require_relative 'unused'\n#{mark(:main)}",
      'unused.rb' => mark(:unused)
    )

    assert_equal %i[main], ReqTest.log
    assert_equal %w[main.rbyte], binaries(package_path)
  end

  def test_require_inside_string_is_not_rewritten
    run_entry(
      'main.rb' => "ReqTest.log << \"call require_relative 'a' first\"\n",
      'a.rb' => ''
    )

    assert_equal ["call require_relative 'a' first"], ReqTest.log
  end

  def test_method_whose_name_ends_with_require_is_not_rewritten
    run_entry(
      'main.rb' => "def ReqTest.my_require(path) = ReqTest.log << path\nReqTest.my_require 'a'\n",
      'a.rb' => mark(:a)
    )

    assert_equal ['a'], ReqTest.log
  end

  def test_multiline_require
    run_entry(
      'main.rb' => "require_relative(\n  'a'\n)\n",
      'a.rb' => mark(:a)
    )

    assert_equal %i[a], ReqTest.log
  end

  def test_require_with_expand_path_and_dir
    run_entry(
      'main.rb' => "require File.expand_path('a', __dir__)\nrequire File.join(__dir__, 'b')\n",
      'a.rb' => mark(:a), 'b.rb' => mark(:b)
    )

    assert_equal %i[a b], ReqTest.log
  end

  def test_autoload
    run_entry(
      'main.rb' => "module ReqTest\n  autoload :Lazy, 'lazy'\nend\nReqTest::Lazy\n",
      'lazy.rb' => "module ReqTest\n  Lazy = :lazy\nend\n#{mark(:lazy)}"
    )

    assert_equal %i[lazy], ReqTest.log
  end

  def test_loading_nested_file_resolves_root_relative_requires
    package_path = build(
      {
        'main.rb' => "require_relative 'app/user'\n",
        'app/user.rb' => "require_relative '../lib/base'\n#{mark(:user)}",
        'lib/base.rb' => mark(:base)
      }
    )

    assert Rubyte.load(File.join(package_path, 'app', 'user.rbyte'))
    assert_equal %i[base user], ReqTest.log
  end

  def test_missing_required_file_raises_load_error
    package_path = build('main.rb' => "require_relative 'a'\n", 'a.rb' => '')
    File.delete(File.join(package_path, 'a.rbyte'))

    assert_raises(LoadError) { Rubyte.load(File.join(package_path, 'main.rbyte')) }
  end

  def test_require_outside_project_root
    write_file('shared/util.rb', mark(:shared))
    package_path = run_entry('main.rb' => "require_relative '../shared/util'\n#{mark(:main)}")

    assert_equal %i[shared main], ReqTest.log
    assert(binaries(package_path).none? { |path| path.include?(File.basename(@tmp_dir)) })
  end

  def test_two_requires_in_one_line_and_multiline_in_nested_file
    run_entry(
      'main.rb' => "require_relative 'lib/a'\n",
      'lib/a.rb' => "require_relative('b'); require_relative(\n  'c'\n)\n#{mark(:a)}",
      'lib/b.rb' => mark(:b), 'lib/c.rb' => mark(:c)
    )

    assert_equal %i[b c a], ReqTest.log
  end

  def test_require_with_file_anchored_paths
    run_entry(
      'main.rb' => <<~RUBY,
        require File.expand_path('../lib/a', __FILE__)
        require File.join(File.dirname(__FILE__), 'lib', 'b')
        require ::File.expand_path("lib/c", File.dirname(__FILE__))
      RUBY
      'lib/a.rb' => mark(:a), 'lib/b.rb' => mark(:b), 'lib/c.rb' => mark(:c)
    )

    assert_equal %i[a b c], ReqTest.log
  end

  def test_require_is_resolved_from_lib_directory
    package_path = run_entry(
      'main.rb' => "require 'mygem'\n",
      'lib/mygem.rb' => "require 'mygem/version'\n#{mark(:mygem)}",
      'lib/mygem/version.rb' => mark(:version)
    )

    assert_equal %i[version mygem], ReqTest.log
    assert_equal %w[lib/mygem.rbyte lib/mygem/version.rbyte main.rbyte], binaries(package_path)
  end

  def test_top_level_autoload
    run_entry(
      'main.rb' => "autoload :ReqTopLazy, 'lazy'\nReqTest.log << ReqTopLazy\n",
      'lazy.rb' => "class ReqTopLazy\nend\n#{mark(:lazy)}"
    )

    assert_equal [:lazy, ReqTopLazy], ReqTest.log
  end

  def test_autoload_with_explicit_receiver
    run_entry(
      'main.rb' => "ReqTest.autoload(:Lazy, 'lazy')\nReqTest::Lazy\n",
      'lazy.rb' => "module ReqTest\n  Lazy = :lazy\nend\n#{mark(:lazy)}"
    )

    assert_equal %i[lazy], ReqTest.log
  end

  def test_dynamic_require_is_left_untouched
    package_path = run_entry(
      'main.rb' => "name = 'json'\nrequire \"\#{name}\"\nrequire name\nReqTest.log << JSON.generate([2])\n",
      'json.rb' => mark(:local_json)
    )

    assert_equal ['[2]'], ReqTest.log
    assert_equal %w[main.rbyte], binaries(package_path)
  end

  def test_kernel_require_still_loads_regular_features
    assert require(File.join(write_file('plain.rb', mark(:plain)).delete_suffix('.rb')))
    assert_equal %i[plain], ReqTest.log
  end

  def test_syntax_error_in_required_file_is_reported
    error = assert_raises(Rubyte::Error) { build('main.rb' => "require_relative 'a'\n", 'a.rb' => 'def broken(') }

    assert_includes error.message, 'a.rb'
  end

  def test_fixture_project_behaves_like_plain_ruby
    package_path = generate(fixture_path('shop', 'app.rb'), package_name: 'shop')

    assert Rubyte.load(File.join(package_path, 'app.rbyte'))
    assert_equal %i[settings plan_product plan_cart priced product cart shop app], Shop.log

    cart = Shop::Cart.new.tap { |c| c << Shop::Product.new('book', 12.5) }
    assert_equal 12.5, Shop::Checkout.call(cart).total
    assert_equal %i[checkout receipt], Shop.log.last(2)
    assert_equal '12.50 EUR', Shop::Product.new('book', 12.5).price_label
    assert_equal %w[app.rbyte config/settings.rbyte lib/shop.rbyte lib/shop/concerns/priced.rbyte lib/shop/log.rbyte
                    lib/shop/models/cart.rbyte lib/shop/models/product.rbyte lib/shop/services/checkout.rbyte
                    lib/shop/services/receipt.rbyte lib/shop/version.rbyte], binaries(package_path)
  end
end
