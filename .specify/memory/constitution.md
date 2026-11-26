<!--
Sync Impact Report
Version change: 1.0.0 → 1.0.1
Modified principles: none
Added sections: none
Removed sections: none
Follow-up TODOs: none; original ratification date recorded as unknown
-->
# datacenter-admin-tools Constitution

## Core Principles

### I. Cross-Platform Functional Equivalence
Bash for Linux and PowerShell for Windows MUST provide the same five
administrative capabilities and equivalent behavior. Results MUST use a
consistent format and express storage and memory sizes in bytes. Operating
system differences MUST remain within their respective implementations; shared
behavior MUST be comparable without requiring shared source code.

### II. Modular Architecture and Separation of Responsibilities
Each capability MUST reside in an independently maintainable and testable
module. Presentation, business logic, and operating-system access MUST remain
separate. The interactive menu MUST route user choices to modules and MUST NOT
contain the query or backup implementation itself. This separation limits
cross-feature impact and supports focused testing.

### III. Native, Minimal Dependencies
Each application MUST use native commands and mechanisms for its operating
system. The project MUST NOT introduce unnecessary external dependencies,
frameworks, databases, graphical interfaces, web services, APIs, or external
service dependencies. The Bash and PowerShell implementations MUST NOT attempt
to share executable code.

### IV. Validated Inputs and Resilient Error Handling
Every user-provided value MUST be validated before use. Implementations MUST
handle invalid or missing paths, insufficient permissions, unavailable devices,
missing system information, and operation failures explicitly. An error in one
capability MUST be reported without terminating the whole application, so the
user can return to the menu or continue with another capability.

### V. Safe and Verifiable Backups
Before copying, implementations MUST validate the source directory and USB
destination and MUST prevent accidental overwriting of existing data. The
backup operation MUST report failures and verify that the requested copy
completed operationally. Each backup MUST generate a catalog containing file
names and their last-modified dates.

## Platform and Architecture Constraints

- The project MUST maintain organized directories for the Linux and Windows
  applications and their independent capability modules.
- Both applications MUST present comparable results for users and MUST retain
  platform-specific behavior only where required by the operating system.
- Neither application may depend on a database, graphical interface, web
  service, API, or external service.

## Quality and Compliance

- Every capability MUST be testable independently on its target platform.
- Tests MUST cover normal operation, invalid input, and applicable exceptional
  conditions; test results MUST demonstrate the functional requirements.
- Code and project documentation MUST describe architecture, installation,
  execution, capabilities, testing, and known limitations for both platforms.
- Feature reviews MUST verify compliance with this constitution, including
  output consistency, byte-based units, input and error handling, and backup
  safety. Deviations MUST be documented and approved through the amendment
  process when they change a governing requirement.

## Governance

This constitution governs technical and quality decisions across the project.
Every amendment MUST document its rationale and impact, receive maintainer
review and approval, and update the version and last-amended date in this file.
Contributors and reviewers MUST assess affected work against these principles;
non-compliant changes MUST be corrected or explicitly resolved through an
approved amendment.

The constitution uses semantic versioning. A MAJOR increment marks a
backward-incompatible removal or redefinition of a governing principle. A MINOR
increment marks a new principle or a material expansion of governance. A PATCH
increment marks a clarification or other non-semantic refinement. The original
ratification date remains unchanged; the last-amended date records the date of
the latest approved amendment.

**Version**: 1.0.1 | **Ratified**: Unknown (original date unavailable) | **Last Amended**: 2026-12-01
