/// Policy text shown in the app. Change the text here and bump [policyVersion];
/// every order stores the version the customer accepted.
const policyVersion = 'v1-2026-12-22';

class PolicySection {
  const PolicySection({required this.title, required this.points});

  final String title;

  /// A line starting with "- " is a sub-point under the numbered point above it.
  final List<String> points;
}

const policySections = <PolicySection>[
  PolicySection(
    title: 'Order cancellation policy',
    points: [
      'Customers cannot cancel an order once it has been confirmed, except where IOT KIT approves cancellation due to an ordering or product-related error.',
      'Cancellation requests must be submitted before dispatch.',
      'Once an order has been dispatched, cancellation requests will not be accepted through the normal cancellation process.',
      'IOT KIT reserves the right to cancel an order if the product is unavailable or an incorrect listing or pricing error occurs.',
    ],
  ),
  PolicySection(
    title: 'Return and replacement policy',
    points: [
      'IOT KIT follows a strict No Return Policy for correctly delivered products.',
      'Customers cannot return a product simply because they changed their mind, no longer need it, or do not like it.',
      'Return or replacement requests will be accepted if the customer receives a product different from the product ordered.',
      'Customers must report an incorrect product within 48 hours of delivery and provide their Order ID along with clear photographs and an unboxing video.',
      'After verification, IOT KIT will arrange an appropriate replacement or refund.',
      'The product must be kept in its original condition with all included components and packaging.',
      'Mandatory Unboxing Video: Customers must record a continuous, unedited video while opening the package. The video should clearly show:',
      '- The sealed package before opening.',
      '- The shipping label and Order ID.',
      '- The complete package opening process.',
      '- All products and components received inside the package.',
      'The unboxing video must be provided as evidence when requesting a return or replacement for an incorrect product. Claims without an unboxing video may be difficult to verify and may not qualify under this policy, subject to applicable consumer protection laws.',
      'Approved refunds will be processed through a suitable method communicated by IOT KIT.',
    ],
  ),
  PolicySection(
    title: 'Important note',
    points: [
      'Please check your order details carefully before placing an order.',
      'Please record a complete unboxing video immediately upon receiving your package and keep it safe until you have verified your order.',
      'Once the correct product is delivered, it cannot be returned or cancelled under this voluntary policy, subject to applicable consumer protection laws.',
    ],
  ),
];

const policyFooter = 'IOT KIT. Learn. Build. Innovate.';
