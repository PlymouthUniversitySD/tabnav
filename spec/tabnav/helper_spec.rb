require 'spec_helper'

describe Tabnav::Helper, :type => :helper do

  describe "render_tabnav" do
    before :each do
      # helper is an instance of a subclass of ActionView::Base
      @template = helper
      @navbar = Tabnav::Navbar.new(@template, {})
      allow(Tabnav::Navbar).to receive(:new).and_return(@navbar)
      helper.output_buffer = ActionView::OutputBuffer.new
    end
    it "should create a new navbar with the template and params and yield it to the block" do
      controller.params["foo"] = "bar"
      expect(Tabnav::Navbar).to receive(:new) do |template, params, options|
        expect(template).to eq(@template)
        expect(params.permit!.to_h).to eq({"foo" => "bar"})
        expect(options).to include(:top_level => true)
        @navbar
      end
      helper.render_tabnav do |n|
        expect(n).to eq(@navbar)
      end
    end

    it "should create a new navbar with any passed options setting it to be the top-level navbar" do
      expect(Tabnav::Navbar).to receive(:new) do |template, params, options|
        expect(template).to eq(@template)
        expect(options).to eq({:class => "my_class", :id => "my_id", :top_level => true})
        @navbar
      end
      helper.render_tabnav :class => "my_class", :id => "my_id" do |n|
        expect(n).to eq(@navbar)
      end
    end

    it "should concat the results of calling render on the navbar" do
      expect(@navbar).to receive(:render_navbar).and_return("Some Navbar Markup")
      helper.render_tabnav {|n| }
      expect(helper.output_buffer.to_s).to eq("Some Navbar Markup")
    end
  end

  it "should be included in ActionController::Base's helpers" do
    expect(ActionController::Base.helpers).to be_a(Tabnav::Helper)
  end
end
