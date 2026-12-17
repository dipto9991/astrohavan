/// Life path number: add all digits of the birth date until one digit remains.
/// 11, 22 and 33 are master numbers and are kept.
int lifePathNumber(DateTime birth) {
  var n = _digitSum(birth.day) + _digitSum(birth.month) + _digitSum(birth.year);
  while (n > 9 && n != 11 && n != 22 && n != 33) {
    n = _digitSum(n);
  }
  return n;
}

int _digitSum(int n) =>
    n.toString().split('').fold(0, (sum, d) => sum + int.parse(d));
