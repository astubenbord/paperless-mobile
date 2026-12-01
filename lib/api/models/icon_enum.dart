import 'package:json_annotation/json_annotation.dart';

@JsonEnum(valueField: 'value')
enum IconEnum {
  archive('archive'),
  bank('bank'),
  basket('basket'),
  bell('bell'),
  bookmark('bookmark'),
  boxes('boxes'),
  briefcase('briefcase'),
  building('building'),
  calculator('calculator'),
  calendar('calendar'),
  camera('camera'),
  cardChecklist('card-checklist'),
  cash('cash'),
  chatLeftText('chat-left-text'),
  checkCircle('check-circle'),
  clipboard('clipboard'),
  clockHistory('clock-history'),
  creditCard('credit-card'),
  download('download'),
  envelope('envelope'),
  exclamationTriangle('exclamation-triangle'),
  fileEarMark('file-earmark'),
  fileEarMarkCheck('file-earmark-check'),
  fileEarMarkLock('file-earmark-lock'),
  fileEarMarkMedical('file-earmark-medical'),
  fileEarMarkPerson('file-earmark-person'),
  fileEarMarkSpreadsheet('file-earmark-spreadsheet'),
  fileText('file-text'),
  files('files'),
  folder('folder'),
  funnel('funnel'),
  gear('gear'),
  globe2('globe2'),
  hash('hash'),
  heart('heart'),
  house('house'),
  inbox('inbox'),
  journals('journals'),
  listTask('list-task'),
  newspaper('newspaper'),
  paperclip('paperclip'),
  people('people'),
  person('person'),
  printer('printer'),
  receipt('receipt'),
  safe('safe'),
  search('search'),
  send('send'),
  shop('shop'),
  stack('stack'),
  stars('stars'),
  tag('tag'),
  tags('tags'),
  telephone('telephone'),
  truck('truck'),
  upcScan('upc-scan'),
  wallet2('wallet2');

  const IconEnum(this.value);

  final String value;

  String toJson() => value;

  @override
  String toString() => value;
}
