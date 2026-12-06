# frozen_string_literal: true

require_relative 'test_helper'

class TestLoader < Minitest::Test
  def test_load_single_file_resolves_its_requires
    package_path = generate(fixture_path('dog.rb'))

    assert Rubyte.load(File.join(package_path, 'dog.rbyte'))
    assert defined?(Dog)
    assert_operator Dog, :<, Animal
  end

  def test_loaded_code_runs
    package_path = generate(fixture_path('dog.rb'))
    Rubyte.load(package_path)

    dog = Dog.new(name: 'Rex', age: 3, breed: 'lab')

    assert_equal 'lab', dog.instance_variable_get(:@breed)
    assert_equal 'Rex', dog.instance_variable_get(:@name)
  end

  def test_load_package
    package_path = generate(fixture_path('dog.rb'))

    assert Rubyte.load(package_path)
    assert defined?(Dog)
    assert_includes $LOAD_PATH, package_path
  end

  def test_load_package_with_nested_directories
    package_path = generate(fixture_path('project'))

    assert Rubyte.load(package_path)
    assert defined?(Standalone)
    assert_operator Cat, :<, Feline
  end

  def test_load_package_does_not_warn_about_redefinitions
    package_path = generate(fixture_path('dog.rb'))

    _, err = capture_io { Rubyte.load(package_path) }

    assert_empty err
  end

  def test_load_directory_without_package_info
    package_path = generate(fixture_path('project'))
    File.delete(File.join(package_path, Rubyte::PackageInfo::FILE_NAME))

    assert Rubyte.load(package_path, load_path: package_path)
    assert defined?(Standalone)
    assert defined?(Cat)
  end

  def test_input_package
    package_path = generate(fixture_path('dog.rb'))

    assert_predicate Rubyte::Loader.new(package_path), :input_package?
    refute_predicate Rubyte::Loader.new(@tmp_dir), :input_package?
    refute_predicate Rubyte::Loader.new(File.join(package_path, 'dog.rbyte')), :input_package?
  end

  def test_load_wrong_extension
    refute Rubyte.load(fixture_path('dog.rb'))
    assert_includes log_output, 'invalid file extension'
  end

  def test_load_missing_path
    error = assert_raises(Rubyte::Error) { Rubyte::Loader.call(tmp_path('missing.rbyte')) }

    assert_includes error.message, 'no such file'
  end

  def test_load_corrupted_binary
    corrupted_path = write_file("corrupted#{Rubyte::RUBYTE_EXTENSION}", 'not a valid instruction sequence')

    refute Rubyte.load(corrupted_path)
    assert_includes log_output, "unable to load #{corrupted_path}"
  end

  def test_load_package_tampered
    package_path = generate(fixture_path('dog.rb'))
    rbyte_path = File.join(package_path, 'dog.rbyte')
    File.binwrite(rbyte_path, "#{File.binread(rbyte_path)}tampered")

    refute Rubyte.load(package_path)
    assert_includes log_output, 'package checksum mismatch'
    refute defined?(Dog)
  end

  def test_load_package_with_injected_binary
    package_path = generate(fixture_path('dog.rb'))
    other_package = generate(fixture_path('project', 'standalone.rb'))
    FileUtils.cp(File.join(other_package, 'standalone.rbyte'), package_path)

    refute Rubyte.load(package_path)
    refute defined?(Standalone)
  end

  def test_load_package_wrong_ruby_version
    package_path = generate(fixture_path('dog.rb'))
    info_path = File.join(package_path, Rubyte::PackageInfo::FILE_NAME)
    File.write(info_path, File.read(info_path).sub(/ruby\.version = .*/, 'ruby.version = 1.0.0'))

    refute Rubyte.load(package_path)
    assert_includes log_output, "package built for ruby 1.0.0, running #{RUBY_VERSION}"
    refute defined?(Dog)
  end

  def test_load_package_same_minor_ruby_version
    package_path = generate(fixture_path('dog.rb'))
    info_path = File.join(package_path, Rubyte::PackageInfo::FILE_NAME)
    patched = "#{RUBY_VERSION.split('.')[0, 2].join('.')}.999"
    File.write(info_path, File.read(info_path).sub(/ruby\.version = .*/, "ruby.version = #{patched}"))

    assert Rubyte.load(package_path)
  end

  def test_load_file_twice_evaluates_once
    package_path = generate(fixture_path('dog.rb'))
    animal_path = File.join(package_path, 'animal.rbyte')

    assert Rubyte.load(animal_path)
    Object.send(:remove_const, :Animal)
    assert Rubyte.load(animal_path)

    refute defined?(Animal)
  end

  def test_failed_evaluation_can_be_retried
    marker_path = tmp_path('ready')
    write_file('lib/boom.rb', "raise 'boom' unless File.exist?(#{marker_path.inspect})\nclass Standalone; end\n")
    package_path = generate(tmp_path('lib', 'boom.rb'))
    boom_path = File.join(package_path, 'boom.rbyte')

    assert_raises(RuntimeError) { Rubyte.load(boom_path) }
    refute_includes Rubyte.loaded_packs, boom_path

    File.write(marker_path, '')
    assert Rubyte.load(boom_path)
    assert defined?(Standalone)
  end

  def test_require_pack_inside_class_body_shares_loaded_state
    write_file('src/base.rb', "class Feline\nend\n")
    write_file('src/cat.rb', "class Cat\n  require_relative 'base'\nend\n")
    write_file('src/main.rb', "require_relative 'base'\nrequire_relative 'cat'\n")
    package_path = generate(tmp_path('src', 'main.rb'))

    _, err = capture_io { assert Rubyte.load(package_path) }

    assert_empty err
    assert defined?(Feline)
  end

  def test_load_package_with_parent_relative_requires
    write_file('src/lib/models/feline.rb', "class Feline\nend\n")
    write_file('src/lib/models/cat.rb', "require_relative '../models/feline.rb'\n\nclass Cat < Feline\nend\n")
    write_file('src/main.rb', "require_relative './lib/models/cat'\n")
    package_path = generate(tmp_path('src', 'main.rb'))

    assert Rubyte.load(File.join(package_path, 'main.rbyte'))
    assert_operator Cat, :<, Feline
  end

  def test_load_package_with_circular_requires
    package_path = generate(fixture_path('circular', 'ping.rb'))

    assert Rubyte.load(package_path)
    assert defined?(Ping)
    assert defined?(Pong)
  end
end
