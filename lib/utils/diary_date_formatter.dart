abstract final class DiaryDateFormatter {
  static const _weekdays = [
    'Segunda-feira',
    'Terça-feira',
    'Quarta-feira',
    'Quinta-feira',
    'Sexta-feira',
    'Sábado',
    'Domingo',
  ];

  static const _months = [
    'janeiro',
    'fevereiro',
    'março',
    'abril',
    'maio',
    'junho',
    'julho',
    'agosto',
    'setembro',
    'outubro',
    'novembro',
    'dezembro',
  ];

  static String currentDate(DateTime date) {
    return '${_weekdays[date.weekday - 1]}, '
        '${date.day} de ${_months[date.month - 1]}';
  }

  static String historyDate(DateTime date) {
    return '${_weekdays[date.weekday - 1]}\n'
        '${date.day} de ${_months[date.month - 1]} de ${date.year}';
  }
}
