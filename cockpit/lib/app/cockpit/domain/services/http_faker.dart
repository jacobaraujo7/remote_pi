import 'package:faker/faker.dart';
import 'package:uuid/uuid.dart';

/// Lista compartilhada pela interpolação, pelo QuickJS e pelo editor.
abstract final class HttpFaker {
  static final generators = <String, Object Function()>{
    'faker.uuid': () => const Uuid().v4(),
    'faker.person.firstName': faker.person.firstName,
    'faker.person.lastName': faker.person.lastName,
    'faker.person.fullName': faker.person.name,
    'faker.internet.email': faker.internet.email,
    'faker.internet.username': faker.internet.userName,
    'faker.internet.domainName': faker.internet.domainName,
    'faker.internet.ipv4': faker.internet.ipv4Address,
    'faker.internet.url': faker.internet.httpsUrl,
    'faker.phone.number': faker.phoneNumber.us,
    'faker.address.streetAddress': faker.address.streetAddress,
    'faker.address.city': faker.address.city,
    'faker.address.state': faker.address.state,
    'faker.address.country': faker.address.country,
    'faker.address.zipCode': faker.address.zipCode,
    'faker.company.name': faker.company.name,
    'faker.date.dateTime': () =>
        faker.date.dateTime(minYear: 2000, maxYear: 2031).toIso8601String(),
    'faker.date.time': faker.date.justTime,
    'faker.number.int': () => faker.randomGenerator.integer(1000000),
    'faker.datatype.boolean': faker.randomGenerator.boolean,
    'faker.lorem.word': faker.lorem.word,
    'faker.lorem.sentence': faker.lorem.sentence,
  };
}
