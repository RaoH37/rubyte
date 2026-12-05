# frozen_string_literal: true

module Rubyte
  class Loader
    class << self
      def call(input_path)
        new(input_path).load
      end
    end

    def initialize(input_path)
      raise Error, "no such file #{input_path}" unless File.exist?(input_path)

      @input_path = input_path
    end

    def load
      if File.file?(@input_path)
        load_file(@input_path)
      elsif input_package?
        # todo vérifier le fichier package.info est loader le package
      else
        Dir[File.join(@input_path, "*#{RUBYTE_EXTENSION}")].each do |path|
          load_file(path)
        end
      end
    end

    def input_package?
      # todo test si le input est un dossier de type package
    end

    private

    def load_file(path)
      raise Error, 'invalid file extension' unless File.extname(path) == RUBYTE_EXTENSION

      byte_code = IO.binread path
      instruction = RubyVM::InstructionSequence.load_from_binary byte_code
      instruction.eval
    end
  end
end
