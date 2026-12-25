class CustomerEntity {
  final String id;
  final String name;
  final String? mobile;
  final String? address;

  CustomerEntity(
      {required this.id, required this.name, this.mobile, this.address});

  CustomerEntity copyWith({String? name, String? mobile, String? address}) {
    return CustomerEntity(
        id: id,
        name: name ?? this.name,
        address: this.address ?? this.address,
        mobile: mobile ?? this.mobile);
  }
}
