# GREYOUT -- CONTROLLED PRODUCT PIVOT & ATRIUM OPTIMIZATION

## Role

Act as a Senior Flutter Developer, Product Engineer and UI/UX Architect.

You are working on the existing GreyOut Flutter application.

This is **not** a complete application rebuild. The existing application
is functional and most features are already implemented. Modify only the
areas explicitly listed below while preserving all other existing
functionality.

**Critical rule: Do not break, rewrite, or remove any existing working
feature outside the scope of this task.**

Before implementation, inspect the codebase, identify dependencies, and
prepare an implementation plan.

------------------------------------------------------------------------

## 1. Open GreyOut to Everyone

GreyOut is changing from a primarily student-focused platform to an
open-for-all platform.

Requirements:

-   Remove mandatory student/college document verification from initial
    app entry.
-   Every user should be able to enter the application using Google
    Authentication.
-   Do not force document verification immediately after login.
-   Users should be able to access the existing general app experience
    without student verification.
-   Preserve the existing authentication implementation wherever
    possible.
-   Do not introduce unnecessary authentication methods.

Google Authentication should be the primary entry method.

------------------------------------------------------------------------

## 2. Activate and Optimize Atrium

Atrium already has existing functionality and business logic. It was
previously locked or disabled.

Your task is to reactivate the existing Atrium implementation.

Requirements:

-   Inspect existing Atrium code, services, navigation, dependencies,
    and business logic.
-   Identify why Atrium is currently locked or inaccessible.
-   Remove the relevant restrictions without rebuilding existing
    functionality.
-   Preserve existing working logic wherever possible.
-   Fix broken dependencies only when required for activation.

### Navigation changes

Currently, Atrium does not have its own accessible navigation option.

Requirements:

-   Replace the existing **Spaces** navigation option with **Atrium**.
-   Remove Spaces from the navigation.
-   Introduce a heart-shaped icon for Atrium.
-   Make the icon clickable and connect it to the existing Atrium
    screen.
-   Ensure navigation works correctly throughout the application.
-   Do not leave dead buttons or placeholder navigation.

Atrium should become a prominent experience in GreyOut.

------------------------------------------------------------------------

## 3. Move Document Verification to Atrium Entry

Verification must no longer appear at the beginning of the application.

### New user journey

Google Authentication\
→ General GreyOut Application\
→ User clicks Atrium\
→ Check verification status\
→ If not verified, open document verification\
→ Document submission\
→ Admin verification\
→ Successful approval\
→ 7-question personality and preference survey\
→ Atrium access\
→ Matching experience

Requirements:

-   Verification is mandatory **only before entering Atrium**.
-   Users must be able to use the remaining permitted app features
    without verification.
-   Previously verified users must not be asked to verify again
    unnecessarily.
-   Pending users should see an appropriate pending screen.
-   Rejected users should receive the rejection reason and an option to
    resubmit.
-   Verification status must be checked securely through the existing
    backend.
-   Do not rely only on frontend navigation restrictions to protect
    Atrium.

Integrate with the existing Firebase Firestore, backend, and Cloudinary
implementation.

Do not duplicate existing verification infrastructure.

------------------------------------------------------------------------

## 4. Atrium Personality and Preference Survey

After successful document verification, but before entering Atrium,
introduce a survey containing **exactly 7 questions**.

Purpose: Understand user preferences, humour, thinking patterns, and
conversational compatibility.

The survey should cover:

1.  Existing meme knowledge and humour preferences.
2.  Type of humour the user enjoys.
3.  Thinking patterns and general perspective.
4.  Conversation style.
5.  Interests and preferences.
6.  Social interaction preferences.
7.  Personality and compatibility preferences.

Requirements:

-   Exactly 7 questions.
-   Simple, engaging, conversational UI.
-   Avoid making it feel like a psychological examination.
-   Use multiple-choice options wherever appropriate.
-   Store survey responses in the existing backend/Firestore
    architecture.
-   Make responses available to the Atrium matching system.
-   Allow users to update preferences through an appropriate flow if
    required.

Do not claim to diagnose psychological conditions or generate clinical
psychological profiles. The survey should capture self-reported
preferences and conversational compatibility.

------------------------------------------------------------------------

## 5. Atrium Matching System

Use survey responses to improve matching.

The matching system should consider:

-   Humour compatibility.
-   Meme preferences.
-   Conversation style.
-   Interests.
-   Thinking and interaction preferences.

First inspect the existing matching logic.

If matching logic already exists, optimize and integrate the new survey
responses into it. Do not unnecessarily replace the existing matching
algorithm.

If the current implementation does not support these preferences,
propose the required changes before implementation.

------------------------------------------------------------------------

## 6. Atrium Color System

Atrium must have its own independent visual identity.

Apply the following exact color palette to Atrium screens and
components:

  Role                 Colour           Hex
  -------------------- ---------------- -----------
  Main background      Warm Ivory       `#F8F4F2`
  Secondary surface    Soft White       `#FFFFFF`
  Primary accent       Dusty Blush      `#EBD5DA`
  Interactive accent   Muted Rose       `#B9798C`
  Primary text         Deep Ink         `#30272D`
  Secondary text       Muted Mauve      `#75666D`
  Borders              Pale Rose Grey   `#E9DFE1`
  Premium accent       Deep Plum        `#563C46`

Requirements:

-   Use centralized theme/color constants.
-   Do not hardcode colors independently in every widget.
-   Apply consistent typography, spacing, buttons, cards, and input
    fields.
-   Maintain readable text contrast.
-   Atrium must feel visually distinct from the rest of GreyOut.
-   Do not apply this palette globally to the entire application.
-   The rest of GreyOut must retain its existing color system.

------------------------------------------------------------------------

## 7. Profile Section -- Remove Specific Options

Inside the existing Profile section, completely remove these two
sections:

1.  GreyOut Arena.
2.  College Leaderboard.

Requirements:

-   Remove their navigation entries.
-   Remove related profile UI components.
-   Remove associated navigation routes only if they are exclusively
    used by these sections.
-   Do not delete shared services, models, or database collections
    without verifying dependencies.
-   Preserve all other Profile functionality.

------------------------------------------------------------------------

## 8. Replace XP with User Behaviour Rating

Currently, the Profile section displays XP. Replace the XP presentation
with a **User Behaviour Rating**.

The rating should be based on feedback provided by other users after
conversations.

Requirements:

-   Remove XP presentation from the profile UI.
-   Introduce a Behaviour Rating component.
-   Allow users to provide feedback after eligible conversations.
-   Avoid allowing unlimited ratings from the same conversation.
-   Prevent self-rating and duplicate submissions.
-   Protect against rating manipulation and spam.
-   Design the rating model to support future aggregation.
-   Show an appropriate state for users who have not received enough
    ratings.

Do not invent a final rating formula.

First inspect the existing XP implementation and identify its
dependencies. Propose a fair rating methodology and get approval before
replacing its underlying logic.

Do not automatically equate low ratings with bad behaviour without
sufficient data.

------------------------------------------------------------------------

## 9. Vent Section

Vent is already functioning and should remain open to everyone.

Requirements:

-   No document verification requirement for Vent.
-   Preserve all existing Vent features and functionality.
-   Do not redesign or rewrite Vent.
-   Do not modify its database or business logic unnecessarily.

------------------------------------------------------------------------

## 10. Application Performance and Stability

Improve overall smoothness without changing the existing product
experience unnecessarily.

Inspect:

-   Unnecessary rebuilds.
-   Slow screen transitions.
-   Duplicate API calls.
-   Inefficient Firestore listeners.
-   Unnecessary network requests.
-   Image loading performance.
-   Memory leaks and controller disposal.
-   Loading and error states.

Optimize only where measurable improvements are possible.

Do not introduce unnecessary packages or architecture migrations.

------------------------------------------------------------------------

# Implementation Rules

1.  First inspect the entire existing project.
2.  Identify the exact files and dependencies affected.
3.  Prepare a change-impact report.
4.  Separate changes into independent implementation phases.
5.  Do not make unrelated changes.
6.  Preserve existing user data.
7.  Do not delete existing database collections.
8.  Do not change production Firebase configuration.
9.  Do not expose API keys or secrets.
10. Use Git checkpoints before major modifications.
11. Reuse the existing backend, Firestore setup, Cloudinary integration,
    and project conventions wherever possible.
12. Do not assume a feature or integration exists without verifying it
    in the codebase.
13. If a requirement conflicts with existing architecture, explain the
    conflict and propose the smallest safe change.
14. Do not implement ambiguous or high-impact changes without approval.

# Required First Response -- Audit Only

Before writing or modifying any code, provide:

A. Existing Atrium implementation analysis.\
B. Current authentication and verification flow.\
C. Current navigation structure.\
D. Existing XP implementation and dependencies.\
E. Existing Profile section structure.\
F. Existing matching algorithm analysis.\
G. Exact files that need modification.\
H. Features that will remain untouched.\
I. Potential risks and migration requirements.\
J. A phased implementation plan.

**Do not modify any code during this first audit. Wait for my approval
before making changes.**

------------------------------------------------------------------------

## Final Objective

Transform GreyOut into an open-for-all social platform while making
Atrium a dedicated, verification-based, personality-preference-driven
matching experience.

Preserve everything else that already works.
