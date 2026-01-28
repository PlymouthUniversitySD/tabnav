require 'spec_helper'

describe Tabnav::Tab do

  describe "accessors" do
    before :each do
      @tab = Tabnav::Tab.new(nil, {})
      @tab.named "A Tab"
    end

    it "should have a name accessor" do
      expect(@tab.name).to eq("A Tab")
    end

    it "should have a link_url accessor" do
      @tab.links_to "/somewhere", :target => "_blank"
      expect(@tab.link_url).to eq("/somewhere")
    end

    it "should have a link_options accessor" do
      @tab.links_to "/somewhere", :target => "_blank"
      expect(@tab.link_options).to eq({:target => "_blank"})
    end

    describe "has_link?" do
      it "should return true if a link url has been set" do
        @tab.links_to "/somewhere"
        expect(@tab.has_link?).to eq(true)
      end

      it "should return false otherwise" do
        expect(@tab.has_link?).to eq(false)
      end
    end
  end

  describe "render" do
    before :each do
      @template = create_view
    end
    it "should output a li containing a span with the name if no link given" do
      t = Tabnav::Tab.new(@template, {})
      t.named "A Tab"
      html = t.render
      expect(html).to eq("<li><span>A Tab</span></li>")
      expect(html).to be_html_safe
    end

    it "should output a li containing a link with the name" do
      t = Tabnav::Tab.new(@template, {})
      t.named "A Tab"
      t.links_to "/wibble"
      html = t.render
      expect(html).to eq("<li><a href=\"/wibble\">A Tab</a></li>")
      expect(html).to be_html_safe
    end

    context "with no name given" do
      it "should output a blank tab if no link given" do
        t = Tabnav::Tab.new(@template, {})
        html = t.render
        expect(html).to eq("<li><span></span></li>")
        expect(html).to be_html_safe
      end

      it "should output an empty link" do
        t = Tabnav::Tab.new(@template, {})
        t.links_to "/wibble"
        html = t.render
        expect(html).to eq("<li><a href=\"/wibble\"></a></li>")
        expect(html).to be_html_safe
      end
    end

    it "should pass the options given on creation to the li" do
      expect(@template).to receive(:content_tag).with(:li, {:id => "my_id", :class => "my_class"}).and_return(:some_markup)
      t = Tabnav::Tab.new(@template, {}, :id => "my_id", :class => "my_class")
      t.named "A Tab"
      expect(t.render).to eq(:some_markup)
    end

    it "should pass the options given to the link to link_to" do
      expect(@template).to receive(:link_to).with("A Tab", "/wibble", {:class => "link_class", :target => "_blank"}).and_return("A Link")
      t = Tabnav::Tab.new(@template, {})
      t.named "A Tab"
      t.links_to "/wibble", :class => "link_class", :target => "_blank"
      html = t.render
      expect(html).to eq("<li>A Link</li>")
      expect(html).to be_html_safe
    end

    context "with a custom partial" do
      it "should render the partial, assigning the tab" do
        t = Tabnav::Tab.new(@template, {}, :tab_content_partial => 'my_partial')
        t.named "A Tab"
        expect(@template).to receive(:render).with(:partial => 'my_partial', :locals => {:tab => t}).and_return("Custom tab markup")
        expect(t.render).to eq("<li>Custom tab markup</li>")
      end
    end
  end

  describe "highlighting rules" do
    describe "active logic" do
      describe "params based rules" do
        it "should be active if all the optons in the rule match the params" do
          params = {"key1" => "a_value", "key2" => "another_value", "key3" => "something else"}
          t = Tabnav::Tab.new(@template, params)
          t.highlights_on "key1" => "a_value", "key2" => "another_value"
          expect(t).to be_active
        end

        it "should not be active if only some of the values match" do
          params = {"key1" => "a_value", "key2" => "another_value", "key3" => "something else"}
          t = Tabnav::Tab.new(@template, params)
          t.highlights_on "key1" => "a_value", "key2" => "a different value"
          expect(t).not_to be_active
        end

        it "should not be active if some of the values are missing" do
          params = {"key1" => "a_value", "key3" => "something else"}
          t = Tabnav::Tab.new(@template, params)
          t.highlights_on "key1" => "a_value", "key2" => "another_value"
          expect(t).not_to be_active
        end

        it "should be active if any of the rules match" do
          params = {"key1" => "a_value", "key2" => "another_value", "key3" => "something else"}
          t = Tabnav::Tab.new(@template, params)
          t.highlights_on "key1" => "a_value", "key2" => "a different value"
          t.highlights_on "key1" => "a_value"
          t.highlights_on "key2" => "wibble"
          expect(t).to be_active
        end

        it "should treat strings ans symobls at matching" do
          params = {"key1" => "a_value", "key2" => "another_value", "key3" => "something else"}
          t = Tabnav::Tab.new(@template, params)
          t.highlights_on :key1 => "a_value", :key2 => :another_value
          expect(t).to be_active
        end

        it "should allow matching against nil" do
          params = {"key1" => "a_value", "key2" => "another_value", "key3" => "something else"}
          t = Tabnav::Tab.new(@template, params)
          t.highlights_on :key4 => nil
          expect(t).to be_active
        end
      end

      describe "proc based rules" do
        it "should be active if the proc returns true" do
          t = Tabnav::Tab.new(@template, {})
          t.highlights_on Proc.new { true }
          expect(t).to be_active
        end

        it "should not be active if the proc returns false" do
          t = Tabnav::Tab.new(@template, {})
          t.highlights_on Proc.new { false }
          expect(t).not_to be_active
        end

        it "should co-erce the result of the proc to a boolean" do
          t = Tabnav::Tab.new(@template, {})
          t.highlights_on Proc.new { "wibble" }
          expect(t.active?).to eq(true)
        end
      end
    end

    describe "output" do
      before :each do
        @template = create_view
      end
      it "should set the class of the li to active if the tab is highlighted" do
        t = Tabnav::Tab.new(@template, {})
        t.named "A Tab"
        allow(t).to receive(:active?).and_return(true)
        expect(t.render).to eq('<li class="active"><span>A Tab</span></li>')
      end

      it "should merge active with the other classes if highlighted" do
        t = Tabnav::Tab.new(@template, {}, {:class => "my_class"})
        t.named "A Tab"
        allow(t).to receive(:active?).and_return(true)
        expect(t.render).to eq('<li class="my_class active"><span>A Tab</span></li>')
      end

      it "should not modify the existing html_options on the tab" do
        t = Tabnav::Tab.new(@template, {}, {:class => "my_class"})
        t.named "A Tab"
        allow(t).to receive(:active?).and_return(true)
        t.render
        allow(t).to receive(:active?).and_return(false)
        expect(t.render).to eq('<li class="my_class"><span>A Tab</span></li>')
      end
    end
  end
end
