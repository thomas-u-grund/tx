#pragma once
// File formats turned into ones Stata reads. Both throw std::runtime_error.
#include <cstddef>
#include <string>
#include <utility>
#include <vector>

namespace tx {

// JSON lines, or one JSON array of objects, to CSV with every text field quoted. The columns are the keys in order of
// first appearance; nested values stay as JSON text. Returns the number of records.
std::size_t json_to_csv(const std::string& in, const std::string& out);

// XML to CSV: every element named record is one row. Its attributes and the elements and attributes inside it become
// columns, named by their path below the record (author.name, @id). Repeated elements are joined with "; ". Without
// a record name, the element that occurs most often directly below the root is used.
std::size_t xml_to_csv(const std::string& in, const std::string& out, const std::string& record);

// Plain text from a piece of HTML, and a value as it travels to Stata in a CSV file (see tx import).
std::string html_fragment(const std::string& html);
std::string csv_quoted(const std::string& value);

// The text of the main part of a Word document (word/document.xml of the .docx archive): paragraphs on their own
// lines, tabs and line breaks kept. Deleted text of tracked changes is left out.
void docx_to_text(const std::string& xml, const std::string& out);

// The text of a web page, a Rich Text file, the content.xml of an OpenDocument text, or an unpacked EPUB book (in is
// then the folder). Paragraphs on their own lines.
void html_to_text(const std::string& in, const std::string& out);
void rtf_to_text(const std::string& in, const std::string& out);
void odt_to_text(const std::string& content_xml, const std::string& out);
void epub_to_text(const std::string& folder, const std::string& out);

// E-mail: each file is one message (.eml) or a mailbox of them (mbox). One CSV row per message: file, message,
// message_id, in_reply_to, date and datetime (year-month-day, the sender's day and the time in UTC; empty if the Date
// header cannot be read), from_name, from_address, to, cc, subject, text, attachments, attachment_names. The body is
// the plain text part, else the HTML part as text; attachments are counted and named, not read. Unless keep_quoted,
// lines quoted from earlier messages are left out.
struct MailCounts {
    std::size_t messages = 0;
    std::size_t charsets = 0;  // messages with text in a character set that could not be converted
};
MailCounts mail_to_csv(const std::vector<std::pair<std::string, std::string>>& files /* path, name */,
                       const std::string& out, bool keep_quoted);

}  // namespace tx
