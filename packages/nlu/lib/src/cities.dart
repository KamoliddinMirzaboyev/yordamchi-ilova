/// Regions of Uzbekistan the user can pick for the weather and the prayer times.
/// Coordinates are the city centres; the time zone is UTC+5 everywhere in the country.
library;

class City {
  const City(this.id, this.name, this.lat, this.lon);

  final String id;
  final String name;
  final double lat;
  final double lon;
}

const defaultCityId = 'toshkent';

const cities = <City>[
  City('toshkent', 'Toshkent', 41.2995, 69.2401),
  City('samarqand', 'Samarqand', 39.6542, 66.9597),
  City('buxoro', 'Buxoro', 39.7747, 64.4286),
  City('andijon', 'Andijon', 40.7821, 72.3442),
  City('namangan', 'Namangan', 41.0011, 71.6683),
  City('fargona', "Farg'ona", 40.3842, 71.7843),
  City('qoqon', "Qo'qon", 40.5286, 70.9425),
  City('jizzax', 'Jizzax', 40.1158, 67.8422),
  City('guliston', 'Guliston', 40.4897, 68.7842),
  City('navoiy', 'Navoiy', 40.0844, 65.3792),
  City('qarshi', 'Qarshi', 38.8606, 65.7891),
  City('termiz', 'Termiz', 37.2242, 67.2783),
  City('urganch', 'Urganch', 41.5506, 60.6317),
  City('nukus', 'Nukus', 42.4531, 59.6103),
];

/// The listed city closest to a position (its coordinates are kept: only the name is borrowed).
City nearestCity(double lat, double lon) {
  City best = cities.first;
  var bestD = double.infinity;
  for (final c in cities) {
    final dLat = c.lat - lat;
    final dLon =
        (c.lon - lon) *
        0.76; // degrees of longitude are shorter at this latitude
    final d = dLat * dLat + dLon * dLon;
    if (d < bestD) {
      bestD = d;
      best = c;
    }
  }
  return City(best.id, best.name, lat, lon);
}

City cityById(String? id) =>
    cities.firstWhere((c) => c.id == id, orElse: () => cities.first);
