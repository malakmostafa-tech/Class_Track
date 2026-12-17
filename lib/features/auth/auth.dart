/// Authentication Feature Module (Module A) - Public API.
///
/// Exports all domain models, validators, reusable UI components,
/// and presentation pages for ClassTrack authentication.
library;

// Domain Layer Exports
export 'domain/entities/auth_user.dart';
export 'domain/models/user_role.dart';
export 'domain/repositories/auth_repository.dart';
export 'domain/usecases/register_with_email.dart';
export 'domain/usecases/send_password_reset_email.dart';
export 'domain/usecases/sign_in_with_email.dart';
export 'domain/validators/auth_validators.dart';

// Presentation Layer Exports (Widgets & Reusable UI)
export 'presentation/widgets/auth_layout.dart';
export 'presentation/widgets/brand_logo.dart';
export 'presentation/widgets/auth_header.dart';
export 'presentation/widgets/auth_text_field.dart';
export 'presentation/widgets/auth_password_field.dart';
export 'presentation/widgets/auth_role_selector.dart';
export 'presentation/widgets/auth_primary_button.dart';
export 'presentation/widgets/auth_info_card.dart';
export 'presentation/widgets/auth_snackbar.dart';
export 'presentation/widgets/reset_password_confirmation.dart';
export 'presentation/navigation/auth_role_navigator.dart';

// Presentation Layer Exports (Pages)
export 'presentation/pages/sign_in_page.dart';
export 'presentation/pages/register_page.dart';
export 'presentation/pages/reset_password_page.dart';
