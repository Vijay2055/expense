import 'package:expense_app/features/Expense/domain/enitty/customer_entity.dart';
import 'package:expense_app/features/Expense/domain/enitty/customer_summary_entity.dart';

extension CustomerSummaryTocustomerEntityX on CustomerSummaryEntity {
  CustomerEntity toCustomerEntity() {
    return CustomerEntity(
      id: id,
      name: name,
      mobile: phone,
      address: address,
    );
  }
}
