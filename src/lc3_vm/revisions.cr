module Lc3Vm
  module Revisions
    enum ISARevision
      Original
      Rev2019
    end

    def revision : ISARevision
      {% if flag?(:lc3_2019) %}
        ISARevision::Rev2019
      {% else %}
        ISARevision::Original
      {% end %}
    end
  end
end
