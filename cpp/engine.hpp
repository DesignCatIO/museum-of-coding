#pragma once

#include <optional>
#include <stdexcept>
#include <string>
#include <string_view>

namespace bench {

enum class Angle { degrees, radians };
enum class Notation { normal, engineering };
inline constexpr int digits = 12;
inline constexpr int limit = 512;

struct Error : std::runtime_error {
    using std::runtime_error::runtime_error;
};

struct Record {
    std::string expression;
    Angle angle;
    double result;
    std::optional<double> prior;
};

std::string format(double number, Notation notation);

class Session {
public:
    Angle angle = Angle::degrees;
    Notation notation = Notation::normal;
    Record calculate(std::string expression);
    void recall(const Record &entry);
    void clear();
    void edit() { committed = false; }
    bool isCommitted() const { return committed; }
    std::optional<double> answer() const { return last; }
    std::string display() const;

private:
    bool committed = false;
    std::optional<double> last;
    std::optional<Record> recalled;
};

} // namespace bench
