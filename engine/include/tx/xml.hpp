#pragma once
// A small non-validating XML reader (defined in convert.cpp).
#include <string>
#include <utility>
#include <vector>

namespace tx {

struct XmlNode {
    std::string name, text;  // text: the character data directly inside, joined
    std::vector<std::pair<std::string, std::string>> attributes;
    std::vector<XmlNode> children;
};

// The root element of the document s; path only names it in messages. Throws std::runtime_error.
XmlNode parse_xml_document(const std::string& s, const std::string& path);

}  // namespace tx
