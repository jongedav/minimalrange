# MinimalRange development guidelines

## Product design

- Communicate spell range through a compact indicator that is understandable at a glance.
- Offer customization for meaningful gameplay preferences and add features only when they address demonstrated needs.
- Complement existing interfaces rather than replacing them.

## User interface

- Prefer native Blizzard settings and controls in the AddOns menu. Use custom components only where native controls are insufficient.
- Keep layouts compact and functional. Reserve colors for meaningful information.
- Avoid decorative cards, gradients, excessive spacing, and unnecessary branding.

## Code quality and performance

- Favor simple, maintainable code with clear module responsibilities. Prefer native APIs and verify behavior specifically against WoW Forever.
- Avoid premature abstractions, speculative defensive programming, and unrelated refactoring.
- Preserve centralized polling and frame pooling. Avoid unnecessary allocations and updates.
- Measure before optimizing. Keep the simpler implementation when measured performance is satisfactory.

## Development workflow

- Keep changes focused on the requested milestone and preserve saved variable compatibility.
- Distinguish confirmed defects from suspected problems. Run relevant syntax checks and tests, and report limitations and remaining manual tests.
- Never commit credentials.
- Never publish or create release tags without explicit authorization.
