# frozen_string_literal: true

module Kernel
  def loaded_packs
    Rubyte.loaded_packs
  end

  def require_pack(path)
    Rubyte.logger.debug "require_pack=#{path}"
    path = path.to_path if path.respond_to? :to_path

    resolved_path = resolve_pack_path(path)
    raise LoadError, "cannot load such file -- #{path}" unless resolved_path

    load_pack(resolved_path)
  end

  def autoload_pack(name, path)
    Object.autoload_pack(name, path)
  end

  def resolve_pack_path(path)
    pack_paths_with_extensions(path).each do |relative_path|
      $LOAD_PATH.each do |load_path|
        candidate = File.expand_path(File.join(load_path, relative_path))
        return candidate if File.exist?(candidate)
      end
    end

    nil
  end

  def load_pack(path)
    return false if loaded_packs.include?(path)

    require_relative '../loader' unless defined?(Rubyte::Loader)
    Rubyte::Loader.call(path)
    true
  end

  def pack_paths_with_extensions(path)
    if path.end_with?(*Rubyte.suffixes)
      [path]
    else
      Rubyte.suffixes.map { |s| "#{path}#{s}" }
    end
  end

  unless private_method_defined?(:rubyte_original_require)
    alias rubyte_original_require require

    private def require(path)
      feature = path.respond_to?(:to_path) ? path.to_path : path
      if feature.is_a?(String) && feature.end_with?(Rubyte::RUBYTE_EXTENSION)
        Rubyte.release_pack_autoloads(feature)
        return require_pack(feature)
      end

      rubyte_original_require(path)
    end

    private :rubyte_original_require
  end
end

class Module
  def autoload_pack(name, path)
    feature = "#{path}#{Rubyte::RUBYTE_EXTENSION}"
    Rubyte.pack_autoloads[feature] << [self, name.to_sym]
    autoload(name, feature)
  end
end
