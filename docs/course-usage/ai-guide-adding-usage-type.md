# AI Guide: Adding a New Usage Type to Immersio

**Purpose**: This guide provides step-by-step instructions for an AI agent to implement a new Usage type across all Immersio repositories.

**Scope**: Cross-repository implementation covering Backend (NestJS), Frontend (Next.js), AI Service (Django), and Adaptive Learning (Django).

**Version**: 1.0  
**Last Updated**: February 2026

---

## Table of Contents

1. [Overview](#overview)
2. [Pre-Implementation Questionnaire](#pre-implementation-questionnaire)
3. [Implementation Roadmap](#implementation-roadmap)
4. [Step-by-Step Implementation](#step-by-step-implementation)
5. [Cross-Repository Synchronization](#cross-repository-synchronization)
6. [Testing & Validation](#testing--validation)
7. [Common Pitfalls](#common-pitfalls)
8. [Rollback Strategy](#rollback-strategy)

---

## Overview

### What is a Usage Type?

The `Usage` enum is a core classification system in Immersio that defines different types of learning content and activities. It appears in **all four main repositories** and must remain synchronized:

- **immersio-backend-nestjs**: Database schema, API validation, business logic
- **immersio-frontend-nextjs**: UI display, course creation, lesson flow
- **immersio-ai-service-django**: AI content generation, prompts, assessments
- **adaptive-learning-django**: Reports, analytics, scoring algorithms

### Why This Guide Exists

Adding a Usage type requires changes across multiple repositories. This guide ensures:
- ✅ **Consistency** - All systems recognize the new type
- ✅ **Completeness** - No missing implementations
- ✅ **Correctness** - Proper categorization and behavior
- ✅ **Quality** - Comprehensive testing

### Estimated Effort

| Complexity | Time Estimate | Example |
|------------|---------------|---------|
| Simple (variation of existing) | 4-8 hours | Adding `VOCABULARY_COURSE` similar to `SKILLS_COURSE` |
| Moderate (new category) | 1-2 days | Adding `WRITING_PLACEMENT` as new placement type |
| Complex (unique behavior) | 3-5 days | Adding `ADAPTIVE_ASSESSMENT` with custom logic |

---

## Pre-Implementation Questionnaire

**⚠️ CRITICAL: You MUST ask the user these questions before starting implementation.**

### Section 1: Basic Information

```
Q1: What is the official name of the new usage type?
    Format: UPPERCASE_WITH_UNDERSCORES
    Example: CONVERSATION_PRACTICE, WRITING_COURSE, GRAMMAR_PLACEMENT
    
    Answer: ___________________

Q2: What is the primary purpose of this usage type?
    Provide a 1-2 sentence description.
    
    Answer: ___________________

Q3: Will this be used in production immediately?
    ☐ Yes - Full implementation and testing required
    ☐ No - Placeholder implementation acceptable
    
    Answer: ___________________
```

### Section 2: Classification

```
Q4: What is the PRIMARY classification?
    ☐ A) Course - Ongoing learning content
    ☐ B) Placement Test - Initial diagnostic assessment
    ☐ C) Lesson Evaluation - Assessment after lesson completion
    ☐ D) Learning Evaluation - Skill-specific assessment
    ☐ E) Other - Describe: ___________________
    
    Answer: ___________________

Q5: Which existing usage type is this MOST SIMILAR to?
    This helps identify implementation patterns.
    Options: COURSE, SKILLS_COURSE, READING_COURSE, SHORTS_COURSE, 
             LISTENING_PLACEMENT, LESSON_EVALUATION, etc.
    
    Answer: ___________________

Q6: Is this a language learning course/test?
    ☐ Yes - Involves language acquisition
    ☐ No - Skills-based or other
    
    Answer: ___________________
```

### Section 3: Content & Activities

```
Q7: Which activity types (DrillTypes) should be available?
    Select ALL that apply:
    ☐ flashCards
    ☐ multipleChoices
    ☐ listeningMultipleChoices
    ☐ spokenAnswer
    ☐ speakingAnalyzer
    ☐ trueOrFalses
    ☐ videoExplanation
    ☐ writingAdvisor
    ☐ imageMultipleChoices
    ☐ videoMultipleChoices
    ☐ ieltsSpeaking
    ☐ lessonInput
    ☐ Other: ___________________
    
    Answer: ___________________

Q8: Does this usage type generate dialogs/conversations?
    ☐ Yes - Like COURSE, SHORTS_COURSE
    ☐ No - Like SKILLS_COURSE, READING_COURSE
    ☐ Partial - Some lessons have dialogs
    
    Answer: ___________________

Q9: Should AI-generated content be supported?
    ☐ Yes - AI can generate activities
    ☐ No - Manual creation only
    
    Answer: ___________________

Q10: Does it require specific media types?
     ☐ Audio required
     ☐ Images required
     ☐ Video required
     ☐ No special requirements
     
     Answer: ___________________
```

### Section 4: Learning Behavior

```
Q11: Should flashcards be inverted?
     ☐ Yes - Show definition first (like READING_COURSE)
     ☐ No - Show term first (like COURSE)
     ☐ N/A - No flashcards
     
     Answer: ___________________

Q12: Should it augment from dialog content?
     ☐ Yes - Generate activities from conversations (like SHORTS_COURSE)
     ☐ No - Activities are independent
     
     Answer: ___________________

Q13: Should it include ImmyTalk (AI conversation)?
     ☐ Yes - If language learning with supported languages
     ☐ No - No AI conversation features
     
     Answer: ___________________

Q14: Is there a skill focus?
     ☐ None - General course
     ☐ Reading
     ☐ Listening
     ☐ Speaking
     ☐ Writing
     ☐ Multiple - List: ___________________
     
     Answer: ___________________
```

### Section 5: Assessment & Reporting

```
Q15: Does this generate lesson evaluations?
     ☐ Yes - Which type? LESSON_EVALUATION or LESSON_EVALUATION_READING
     ☐ No - No automatic evaluations
     
     Answer: ___________________

Q16: What type of reports should be generated?
     ☐ Standard progress reports (time-series, exposure, success rate)
     ☐ Placement reports (CEFR-based, attempt-focused)
     ☐ Evaluation reports (lesson completion, attempt-focused)
     ☐ Custom reports - Describe: ___________________
     
     Answer: ___________________

Q17: Should it support multiple attempts?
     ☐ Yes - Users can retry (like tests and evaluations)
     ☐ No - Single attempt only (like courses)
     
     Answer: ___________________

Q18: Should it track CEFR levels?
     ☐ Yes - Activities tagged with CEFR (like placements)
     ☐ No - CEFR not relevant
     
     Answer: ___________________

Q19: Which scoring strategy?
     ☐ Placement/Testing - Stricter thresholds
     ☐ Learning - Lenient thresholds for progress
     
     Answer: ___________________

Q20: Should students be groupable into cohorts?
     ☐ Yes - Can assign to cohorts
     ☐ No - Individual use only
     
     Answer: ___________________
```

### Section 6: UI & Display

```
Q21: Should lesson titles be shown in the lesson editor?
     ☐ Yes - Standard behavior
     ☐ No - Hide titles (like tests/evaluations)
     
     Answer: ___________________

Q22: Should lesson count be shown on course library cards?
     ☐ Yes - Display lesson count
     ☐ No - Hide lesson count
     
     Answer: ___________________

Q23: What icon should represent this usage type?
     Choose from Iconsax React library or describe:
     
     Answer: ___________________

Q24: What is the user-friendly display label?
     English: ___________________
     Other languages (if known): ___________________
     
     Answer: ___________________

Q25: Should it show vocabulary section in lesson editor?
     ☐ Yes - Show vocabulary section
     ☐ No - Hide vocabulary section
     
     Answer: ___________________

Q26: Should reading content display as sequential items?
     ☐ Yes - Like READING_COURSE
     ☐ No - Standard display
     
     Answer: ___________________
```

### Section 7: Advanced Features

```
Q27: Should it include items from previous courses?
     ☐ Yes - Review previous content
     ☐ No - Self-contained
     
     Answer: ___________________

Q28: Does it need classroom activity integration?
     ☐ Yes - Supports classroom tests
     ☐ No - Self-study only
     
     Answer: ___________________

Q29: Are there special permissions or roles required?
     ☐ Yes - Describe: ___________________
     ☐ No - Standard permissions
     
     Answer: ___________________

Q30: Are there unique validation rules?
     ☐ Yes - Describe: ___________________
     ☐ No - Standard validation
     
     Answer: ___________________
```

---

## Implementation Roadmap

**Implementation Order** (MUST follow this sequence):

```
1. Backend (NestJS)
   ├─ Create database migration (manual)
   ├─ Update Prisma schema
   ├─ Update usage helpers
   ├─ Update course services
   └─ Run Prisma generate (DO NOT migrate)

2. Frontend (Next.js)
   ├─ Update TypeScript enums
   ├─ Add translations
   ├─ Update helper functions
   ├─ Update screen selectors
   ├─ Add icon
   └─ Update course creation forms

3. AI Service (Django)
   ├─ Update usage enum
   ├─ Update utility functions
   ├─ Create prompt templates (if needed)
   ├─ Update activity generators
   └─ Add AI endpoint handlers (if needed)

4. Adaptive Learning (Django)
   ├─ Update usage enum
   ├─ Update usage selection manager
   ├─ Update report routing
   └─ Add custom report logic (if needed)

5. Cross-Repository Verification
   ├─ Verify enum consistency
   ├─ Test API contracts
   ├─ Run integration tests
   └─ Manual UI testing
```

---

## Step-by-Step Implementation

### PHASE 1: Backend (immersio-backend-nestjs)

#### Step 1.1: Create Migration File (MANUAL)

**⚠️ CRITICAL: DO NOT run `npx prisma migrate dev` or any migration commands.**

**Location**: `immersio-backend-nestjs/prisma/migrations/`

**Action**: Create a new directory with format: `YYYYMMDDHHMMSS_add_[usage_name]/`

**Example**: `20260216120000_add_writing_placement/`

Inside the directory, create `migration.sql`:

```sql
-- Add new usage type to Usage enum
ALTER TYPE "Usage" ADD VALUE 'YOUR_NEW_USAGE';
```

**Verification**:
- [ ] Directory created with timestamp format
- [ ] `migration.sql` file created
- [ ] SQL syntax is correct
- [ ] File committed to git (but NOT executed)

---

#### Step 1.2: Update Prisma Schema

**File**: `immersio-backend-nestjs/prisma/schema.prisma` (around line 2469)

**Action**: Add your new usage type to the Usage enum

```prisma
enum Usage {
    COURSE
    LISTENING_PLACEMENT
    SPEAKING_PLACEMENT
    READING_PLACEMENT
    LESSON_EVALUATION
    LESSON_EVALUATION_READING
    LISTENING_LEARNING_EVALUATION
    SPEAKING_LEARNING_EVALUATION
    READING_LEARNING_EVALUATION
    TEST_PREPARATION
    SKILLS_COURSE
    FLASHCARD_REVIEW
    READING_COURSE
    SHORTS_COURSE
    CLASSROOM_ACTIVITY
    YOUR_NEW_USAGE  // ← Add here
}
```

**After editing, run**:

```bash
cd immersio-backend-nestjs
npx prisma generate
```

This updates TypeScript types without running migrations.

**Verification**:
- [ ] Enum value added to schema
- [ ] `npx prisma generate` completed successfully
- [ ] No errors in terminal

---

#### Step 1.3: Update Usage Helper Functions

**File**: `immersio-backend-nestjs/src/helpers/usage-helper.ts`

**Action**: Update ALL relevant helper functions based on questionnaire answers.

##### 1.3a: Course Classification (if course)

```typescript
export function isCourse(usage: Usage): boolean {
    return usage === Usage.COURSE || 
           usage === Usage.SKILLS_COURSE || 
           usage === Usage.READING_COURSE || 
           usage === Usage.SHORTS_COURSE ||
           usage === Usage.YOUR_NEW_USAGE;  // ← Add if Q4 = Course
}

export function getCourseUsages(): Usage[] {
    return [
        Usage.COURSE, 
        Usage.SKILLS_COURSE, 
        Usage.READING_COURSE, 
        Usage.SHORTS_COURSE,
        Usage.YOUR_NEW_USAGE  // ← Add if Q4 = Course
    ];
}
```

##### 1.3b: Language Course Classification (if Q6 = Yes)

```typescript
export function isLanguageCourse(usage: Usage): boolean {
    return usage === Usage.COURSE || 
           usage === Usage.READING_COURSE || 
           usage === Usage.SHORTS_COURSE ||
           usage === Usage.YOUR_NEW_USAGE;  // ← Add if Q6 = Yes
}
```

##### 1.3c: Test/Evaluation Classification (if Q4 = B, C, or D)

```typescript
export function isTest(usage: Usage): boolean {
    if (
        usage === Usage.LISTENING_PLACEMENT ||
        usage === Usage.READING_PLACEMENT ||
        usage === Usage.SPEAKING_PLACEMENT ||
        usage === Usage.LESSON_EVALUATION ||
        usage === Usage.LESSON_EVALUATION_READING ||
        usage === Usage.YOUR_NEW_USAGE  // ← Add if test/evaluation
    ) {
        return true;
    }
    return false;
}

export function isPlacement(usage: Usage): boolean {
    return usage === Usage.LISTENING_PLACEMENT || 
           usage === Usage.READING_PLACEMENT || 
           usage === Usage.SPEAKING_PLACEMENT ||
           usage === Usage.YOUR_NEW_USAGE;  // ← Add if Q4 = Placement
}

export function isEvaluation(usage: Usage): boolean {
    return usage === Usage.LESSON_EVALUATION || 
           usage === Usage.LESSON_EVALUATION_READING ||
           usage === Usage.YOUR_NEW_USAGE;  // ← Add if Q4 = Evaluation
}
```

##### 1.3d: CRITICAL - Define Allowed DrillTypes (MANDATORY)

**Based on Q7 (activity types), add a case**:

```typescript
export function getDrillTypesByUsage(usageCourse: Usage): DrillType[] {
    const commonDrillTypes = [
        DrillType.flashCards, 
        DrillType.multipleChoices, 
        DrillType.trueOrFalses, 
        DrillType.lessonInput
    ];

    switch (usageCourse) {
        case Usage.YOUR_NEW_USAGE:
            return [
                ...commonDrillTypes,
                // Add all DrillTypes from Q7
                DrillType.spokenAnswer,
                DrillType.videoExplanation,
                // etc.
            ];
        
        // ... existing cases ...
        
        default:
            return [DrillType.lessonInput];
    }
}
```

##### 1.3e: Other Helper Functions

Update based on questionnaire:

```typescript
// Q11: Inverted flashcards
export function isInvertedFlashcardCourse(usage: Usage): boolean {
    return usage === Usage.READING_COURSE || 
           usage === Usage.SHORTS_COURSE ||
           usage === Usage.YOUR_NEW_USAGE;  // Add if Q11 = Yes
}

// Q12: Augment from dialog
export function willAugmentFromDialog(usage: Usage): boolean {
    return usage === Usage.SHORTS_COURSE ||
           usage === Usage.YOUR_NEW_USAGE;  // Add if Q12 = Yes
}

// Q15: Lesson evaluation
export function hasLessonEvaluation(usage: Usage): boolean {
    return usage === Usage.COURSE || 
           usage === Usage.SKILLS_COURSE || 
           usage === Usage.READING_COURSE || 
           usage === Usage.SHORTS_COURSE ||
           usage === Usage.YOUR_NEW_USAGE;  // Add if Q15 = Yes
}

// Q21: Show lesson title in editor
export function showLessonTitleInLessonEditor(usage: Usage): boolean {
    if (isTest(usage) || isEvaluation(usage)) {
        return false;  // Tests/evaluations hide titles
    }
    // Add special logic if needed
    return true;
}
```

**Verification**:
- [ ] All relevant functions updated
- [ ] `getDrillTypesByUsage()` has a case for new type
- [ ] TypeScript compilation passes

---

#### Step 1.4: Update Course Usage Service

**File**: `immersio-backend-nestjs/src/modules/courses/services/course-usage.service.ts`

**Action**: Update all categorization methods

```typescript
@Injectable()
export class CourseUsageService {
    
    // If placement test (Q4 = B)
    isPlacement(usage: Usage): boolean {
        return usage === Usage.LISTENING_PLACEMENT || 
               usage === Usage.READING_PLACEMENT || 
               usage === Usage.SPEAKING_PLACEMENT ||
               usage === Usage.YOUR_NEW_USAGE;  // Add if Q4 = B
    }

    // If course (Q4 = A)
    isCourse(usage: Usage): boolean {
        return usage === Usage.COURSE || 
               usage === Usage.SKILLS_COURSE || 
               usage === Usage.READING_COURSE || 
               usage === Usage.SHORTS_COURSE ||
               usage === Usage.YOUR_NEW_USAGE;  // Add if Q4 = A
    }

    // If needs aggregate reports (Q16)
    needsAggregateReport(usage: Usage): boolean {
        return usage === Usage.COURSE || 
               usage === Usage.SKILLS_COURSE || 
               usage === Usage.READING_COURSE || 
               usage === Usage.SHORTS_COURSE ||
               usage === Usage.YOUR_NEW_USAGE;  // Add based on Q16
    }

    // Group methods
    groupUsagesCourse(): Usage[] {
        return [
            Usage.COURSE, 
            Usage.SKILLS_COURSE, 
            Usage.READING_COURSE, 
            Usage.SHORTS_COURSE,
            Usage.YOUR_NEW_USAGE  // Add if course
        ];
    }

    groupUsagesPlacement(): Usage[] {
        return [
            Usage.LISTENING_PLACEMENT, 
            Usage.READING_PLACEMENT, 
            Usage.SPEAKING_PLACEMENT,
            Usage.YOUR_NEW_USAGE  // Add if placement
        ];
    }

    groupUsagesEvaluation(): Usage[] {
        return [
            Usage.LESSON_EVALUATION_READING, 
            Usage.LESSON_EVALUATION, 
            Usage.LISTENING_LEARNING_EVALUATION,  
            Usage.SPEAKING_LEARNING_EVALUATION,
            Usage.YOUR_NEW_USAGE  // Add if evaluation
        ];
    }

    // Q15: Evaluation mapping
    whichEvaluationForCourse(usage: Usage): Usage {
        if (usage === Usage.READING_COURSE) {
            return Usage.LESSON_EVALUATION_READING;
        }
        if (usage === Usage.YOUR_NEW_USAGE) {
            return Usage.YOUR_EVALUATION_TYPE;  // From Q15
        }
        return Usage.LESSON_EVALUATION;
    }

    // Q13: ImmyTalk integration
    async includeImmyTalkInCourse(
        usage: Usage, 
        language: PlainCourseLanguageDto, 
        subdomainId: string
    ): Promise<boolean> {
        if (usage === Usage.COURSE || 
            usage === Usage.SKILLS_COURSE || 
            usage === Usage.READING_COURSE || 
            usage === Usage.SHORTS_COURSE ||
            usage === Usage.YOUR_NEW_USAGE  // Add if Q13 = Yes
        ) {
            if (this.isLanguageSupported(language)) {
                return true;
            }
        }
        return false;
    }
}
```

**Verification**:
- [ ] All methods updated
- [ ] Grouping is consistent
- [ ] No TypeScript errors

---

### PHASE 2: Frontend (immersio-frontend-nextjs)

#### Step 2.1: Update TypeScript Enum

**File**: `immersio-frontend-nextjs/src/common/enums.ts`

**Action**: Add to UsageCourse enum

```typescript
export enum UsageCourse {
  Course = 'COURSE',
  ListeningPlacement = 'LISTENING_PLACEMENT',
  SpeakingPlacement = 'SPEAKING_PLACEMENT',
  ReadingPlacement = 'READING_PLACEMENT',
  LessonEvaluation = 'LESSON_EVALUATION',
  LessonEvaluationReading = 'LESSON_EVALUATION_READING',
  ListeningLearningEvaluation = 'LISTENING_LEARNING_EVALUATION',
  SpeakingLearningEvaluation = 'SPEAKING_LEARNING_EVALUATION',
  ReadingLearningEvaluation = 'READING_LEARNING_EVALUATION',
  TestPreparation = 'TEST_PREPARATION',
  SkillsCourse = 'SKILLS_COURSE',
  FlashcardReview = 'FLASHCARD_REVIEW',
  ReadingCourse = 'READING_COURSE',
  ShortsCourse = 'SHORTS_COURSE',
  ClassroomActivity = 'CLASSROOM_ACTIVITY',
  YourNewUsage = 'YOUR_NEW_USAGE',  // ← Add here (PascalCase key, SCREAMING_SNAKE_CASE value)
}
```

**Verification**:
- [ ] Enum value added
- [ ] Key is PascalCase
- [ ] Value matches backend exactly

---

#### Step 2.2: Add Translations

**Files**: 
- `immersio-frontend-nextjs/public/locales/en/common.json`
- Repeat for other language files (es, fr, etc.)

**Action**: Add display labels

```json
{
  "usage": {
    "COURSE": "Course",
    "LISTENING_PLACEMENT": "Listening Placement Test",
    "SPEAKING_PLACEMENT": "Speaking Placement Test",
    "READING_PLACEMENT": "Reading Placement Test",
    "LESSON_EVALUATION": "Lesson Evaluation",
    "LESSON_EVALUATION_READING": "Reading Lesson Evaluation",
    "LISTENING_LEARNING_EVALUATION": "Listening Learning Evaluation",
    "SPEAKING_LEARNING_EVALUATION": "Speaking Learning Evaluation",
    "READING_LEARNING_EVALUATION": "Reading Learning Evaluation",
    "TEST_PREPARATION": "Test Preparation",
    "SKILLS_COURSE": "Skills Course",
    "FLASHCARD_REVIEW": "Flashcard Review",
    "READING_COURSE": "Reading Course",
    "SHORTS_COURSE": "Shorts Course",
    "CLASSROOM_ACTIVITY": "Classroom Activity",
    "YOUR_NEW_USAGE": "Your Display Label from Q24"
  }
}
```

**Verification**:
- [ ] Translation added to en.json
- [ ] Translations added to other language files
- [ ] Label matches Q24 answer

---

#### Step 2.3: Update Screen Selection Logic

**File**: `immersio-frontend-nextjs/src/helper/usage-screen-selection-helper.ts`

**Action**: Map drill types to screens

```typescript
export function lessonFlowActivityScreenSelect(
  drillType: DrillType | undefined,
  usage: UsageCourse | undefined,
): LessonFlowScreenSelector {
  switch (usage) {
    case UsageCourse.YourNewUsage:
      switch (drillType) {
        case DrillType.MultipleChoices:
          return LessonFlowScreenSelector.LessonFlowMultipleChoice;
        case DrillType.FlashCard:
          return LessonFlowScreenSelector.LessonFlowFlashcard;
        case DrillType.SpokenAnswer:
          return LessonFlowScreenSelector.LessonFlowSpokenAnswer;
        // Map all drill types from Q7
        default:
          return LessonFlowScreenSelector.UnknownCase;
      }
    
    // ... existing cases ...
    
    default:
      return LessonFlowScreenSelector.UnknownCase;
  }
}
```

**Action**: Define end-of-session screen

```typescript
export function lessonFlowEndOfSessionScreenSelect(
  usage: UsageCourse | undefined,
): LessonFlowScreenSelector {
  switch (usage) {
    case UsageCourse.YourNewUsage:
      // If test/evaluation (Q4 = B, C, D):
      return LessonFlowScreenSelector.LessonEvaluationEndOfSession;
      // If course (Q4 = A):
      // return LessonFlowScreenSelector.LessonFlowEndOfSession;
    
    // ... existing cases ...
    
    default:
      return LessonFlowScreenSelector.UnknownCase;
  }
}
```

**Verification**:
- [ ] All drill types from Q7 are mapped
- [ ] End-of-session screen is appropriate
- [ ] No TypeScript errors

---

#### Step 2.4: Update Helper Functions

**File**: `immersio-frontend-nextjs/src/helper/usage-course-and-drilltype-helper.ts`

**Action**: Update classification functions based on questionnaire

```typescript
// Q4 = A (Course)
export function isCourse(usage: UsageCourse): boolean {
  return (
    usage === UsageCourse.Course ||
    usage === UsageCourse.SkillsCourse ||
    usage === UsageCourse.ReadingCourse ||
    usage === UsageCourse.ShortsCourse ||
    usage === UsageCourse.YourNewUsage  // Add if Q4 = A
  );
}

// Q4 = B, C, D (Test/Evaluation)
export function isTest(usage: UsageCourse): boolean {
  if (
    usage === UsageCourse.ListeningPlacement ||
    usage === UsageCourse.ReadingPlacement ||
    usage === UsageCourse.SpeakingPlacement ||
    usage === UsageCourse.LessonEvaluation ||
    usage === UsageCourse.LessonEvaluationReading ||
    usage === UsageCourse.YourNewUsage  // Add if test/evaluation
  ) {
    return true;
  }
  return false;
}

// Q6 = Yes (Language course)
export function isLanguageCourse(usage: UsageCourse): boolean {
  return (
    usage === UsageCourse.Course ||
    usage === UsageCourse.ReadingCourse ||
    usage === UsageCourse.ShortsCourse ||
    usage === UsageCourse.YourNewUsage  // Add if Q6 = Yes
  );
}

// Q21 (Show lesson title)
export function showLessonTitleInLessonEditor(usage: UsageCourse): boolean {
  if (isTest(usage) || isEvaluation(usage)) {
    return false;  // Tests hide titles
  }
  return true;  // Or add custom logic
}

// Q25 (Show vocabulary)
export function showVocabularyInLessonEditor(usage: UsageCourse): boolean {
  if (usage === UsageCourse.ReadingCourse || 
      usage === UsageCourse.YourNewUsage) {  // Add based on Q25
    return true;
  }
  return false;
}

// Translation key mapping (Q24)
export const getUsageTranslationKey = (usage: UsageCourse): string => {
  switch (usage) {
    case UsageCourse.Course:
      return 'course_creator.conversation';
    case UsageCourse.YourNewUsage:
      return 'course_creator.your_new_usage';  // Match translation key
    default:
      return 'general.course';
  }
};
```

**Verification**:
- [ ] All relevant helper functions updated
- [ ] Behavior matches questionnaire answers
- [ ] Translation keys are correct

---

#### Step 2.5: Add Icon

**File**: `immersio-frontend-nextjs/src/components/atoms/UsageCourseIcon.tsx`

**Action**: Add icon case based on Q23

```typescript
import { Book1, DocumentText, MessageQuestion, VideoPlay, YourIcon } from 'iconsax-react';

export const UsageCourseIcon = ({
  usage,
  size = 20,
  color = COLORS.primary100,
  className,
}: UsageCourseIconProps) => {
  const iconProps = {
    size,
    ...(className ? { className } : { color }),
  };

  switch (usage) {
    case UsageCourse.Course:
      return <MessageQuestion {...iconProps} />;
    case UsageCourse.ReadingCourse:
      return <Book1 {...iconProps} />;
    case UsageCourse.YourNewUsage:
      return <YourIcon {...iconProps} />;  // Icon from Q23
    default:
      return <Book1 {...iconProps} />;
  }
};
```

**Verification**:
- [ ] Icon imported from iconsax-react
- [ ] Icon displays at multiple sizes
- [ ] Icon is visible on light and dark backgrounds

---

#### Step 2.6: Update Course Creation Forms

**File**: `immersio-frontend-nextjs/src/components/organisms/CourseCreator/CourseGenerationForm.tsx`

**Action**: Add to form logic

```typescript
usage: (() => {
  switch (selectedCourseType) {
    case UsageCourse.SkillsCourse:
      return UsageCourse.SkillsCourse;
    case UsageCourse.Course:
      return UsageCourse.Course;
    case UsageCourse.ReadingCourse:
      return UsageCourse.ReadingCourse;
    case UsageCourse.ShortsCourse:
      return UsageCourse.ShortsCourse;
    case UsageCourse.YourNewUsage:
      return UsageCourse.YourNewUsage;  // ← Add here
    default:
      return UsageCourse.Course;
  }
})(),
```

**Verification**:
- [ ] Can select new type in course creation
- [ ] Form submits successfully
- [ ] Course appears in library with correct icon/label

---

### PHASE 3: AI Service (immersio-ai-service-django)

#### Step 3.1: Update Usage Enum

**File**: `immersio-ai-service-django/activity_evaluation/enums.py`

**Action**: Add enum value

```python
class Usage(Enum):
    COURSE = "COURSE"
    READING_COURSE = "READING_COURSE"
    SKILLS_COURSE = "SKILLS_COURSE"
    SHORTS_COURSE = "SHORTS_COURSE"
    LESSON_EVALUATION = "LESSON_EVALUATION"
    LESSON_EVALUATION_READING = "LESSON_EVALUATION_READING"
    LISTENING_PLACEMENT = "LISTENING_PLACEMENT"
    READING_PLACEMENT = "READING_PLACEMENT"
    SPEAKING_PLACEMENT = "SPEAKING_PLACEMENT"
    LISTENING_LEARNING_EVALUATION = "LISTENING_LEARNING_EVALUATION"
    SPEAKING_LEARNING_EVALUATION = "SPEAKING_LEARNING_EVALUATION"
    READING_LEARNING_EVALUATION = "READING_LEARNING_EVALUATION"
    TEST_PREPARATION = "TEST_PREPARATION"
    YOUR_NEW_USAGE = "YOUR_NEW_USAGE"  # ← Add here
```

**Verification**:
- [ ] Enum value added
- [ ] Value matches backend/frontend exactly
- [ ] No syntax errors

---

#### Step 3.2: Update Utility Functions

**File**: Various files in `immersio-ai-service-django/`

**Search for usage classification functions and update**:

```python
# If language course (Q6 = Yes)
def is_language_course(usage: Usage) -> bool:
    return usage in [
        Usage.COURSE,
        Usage.READING_COURSE,
        Usage.SHORTS_COURSE,
        Usage.YOUR_NEW_USAGE  # Add if Q6 = Yes
    ]

# If conversation course (Q8 = Yes)
def is_conversation_course(usage: Usage) -> bool:
    return usage in [
        Usage.COURSE,
        Usage.SHORTS_COURSE,
        Usage.YOUR_NEW_USAGE  # Add if Q8 = Yes
    ]

# Add to existing utility method groupings as appropriate
```

**Verification**:
- [ ] All utility functions updated
- [ ] Logic matches questionnaire
- [ ] Tests pass

---

#### Step 3.3: Create Prompt Templates (if Q9 = Yes)

**Location**: `immersio-ai-service-django/prompts/` or relevant location

**Action**: Create prompt templates if AI generation is needed

Only required if Q9 = Yes and usage type needs custom prompts.

**Verification**:
- [ ] Prompt templates created (if needed)
- [ ] Templates tested with sample data

---

### PHASE 4: Adaptive Learning (adaptive-learning-django)

#### Step 4.1: Update Usage Enum

**File**: `adaptive-learning-django/activity_evaluation/enums.py`

**Action**: Add enum value (same as AI Service)

```python
class Usage(Enum):
    COURSE = "COURSE"
    # ... existing values ...
    YOUR_NEW_USAGE = "YOUR_NEW_USAGE"  # ← Add here
```

**Verification**:
- [ ] Enum value added
- [ ] Matches other repositories

---

#### Step 4.2: Update Usage Selection Manager

**File**: `adaptive-learning-django/activity_evaluation/usage_selection_manager.py`

**Action**: Categorize the new usage type

##### 4.2a: Add to Category Method

Based on Q4 (classification):

```python
# If Q4 = B (Placement)
def is_placement(self, usage: Usage):
    """Returns True for placement test usage types."""
    return usage in [
        Usage.READING_PLACEMENT,
        Usage.LISTENING_PLACEMENT,
        Usage.SPEAKING_PLACEMENT,
        Usage.YOUR_NEW_USAGE  # ← Add here
    ]

# If Q4 = C or D (Evaluation)
def is_lesson_evaluation(self, usage: Usage):
    """Returns True for lesson evaluation usage types."""
    return usage in [
        Usage.LESSON_EVALUATION,
        Usage.LESSON_EVALUATION_READING,
        Usage.YOUR_NEW_USAGE  # ← Add here
    ]

# If Q4 = A (Course)
def is_course(self, usage: Usage):
    """Returns True for course-based usage types."""
    return usage in [
        Usage.COURSE,
        Usage.SKILLS_COURSE,
        Usage.READING_COURSE,
        Usage.SHORTS_COURSE,
        Usage.YOUR_NEW_USAGE  # ← Add here
    ]
```

##### 4.2b: Update Behavioral Methods

```python
# Q17 (Multiple attempts)
def requires_multiple_attempts(self, usage: Usage):
    """Returns True for usage types that support multiple attempts."""
    return (self.is_placement(usage) or 
            self.is_lesson_evaluation(usage))
    # Add custom logic if Q17 = Yes but not placement/evaluation

# Q18 (CEFR tracking)
def should_track_cefr_levels(self, usage: Usage):
    """Returns True if CEFR level tracking is relevant."""
    return self.is_placement(usage)
    # Add custom logic if Q18 = Yes but not placement

# Q19 (Scoring strategy)
def uses_placement_scoring(self, usage: Usage):
    """Returns True if placement/testing scoring thresholds should be used."""
    return self.is_placement(usage)
    # Add custom logic if Q19 = Placement but not standard placement

# Q16 (Time-series reports)
def uses_time_series_reports(self, usage: Usage):
    """Returns True for usage types that generate time-windowed course reports."""
    return not (self.is_placement(usage) or 
                self.is_lesson_evaluation(usage))
    # Automatically correct for most cases
```

##### 4.2c: Update Skill-Focus Methods (if Q14 answered)

```python
# If Q14 = Reading
def is_reading_focused(self, usage: Usage):
    """Returns True for reading-focused activities."""
    return usage in [
        Usage.READING_COURSE,
        Usage.READING_PLACEMENT,
        Usage.LESSON_EVALUATION_READING,
        Usage.YOUR_NEW_USAGE  # ← Add if Q14 = Reading
    ]

# Similar for listening, speaking, writing
```

**Verification**:
- [ ] Categorized in appropriate method
- [ ] Behavioral methods return correct values
- [ ] Skill-focus methods updated (if applicable)

---

#### Step 4.3: Update Report Routing (if Q16 = Custom)

**File**: `adaptive-learning-django/activity_evaluation/report_generation/user_report_manager.py`

**Action**: Only update if custom reports needed (Q16 = Custom)

```python
def triage_report_generation(self, course_data: CourseData, raw_data, window_minutes=ONE_YEAR_IN_MINUTES):
    taxonomy_manager = UserEvaluationTaxonomyManager()
    wrapper = ReportWrapper(course_data.course_id, course_data.user_id, course_data.usage)
    
    try:
        if self.usage_selection_manager.is_lesson_evaluation(course_data.usage):
            # Lesson evaluation reports
            report = self.user_evaluation_report_manager.student_lesson_evaluation_report(course_data, raw_data)
            if report.reports:
                wrapper.lesson_evaluation_report_collection = report
                
        elif self.usage_selection_manager.is_placement(course_data.usage):
            # Placement reports
            report = self.placement_report_manager.student_placement_report(course_data, raw_data)
            if report.reports:
                wrapper.lesson_evaluation_report_collection = report
                
        # Add custom routing if Q16 = Custom
        # elif self.usage_selection_manager.is_your_new_category(course_data.usage):
        #     report = self.custom_report_manager.generate_report(course_data, raw_data)
        #     wrapper.custom_report = report
                
        else:
            # Default: Time-series course reports
            grouped_data = taxonomy_manager.generateTimeSeriesUserTaxonomy(raw_data, course_data, window_minutes)
            report = self.student_report(course_data, grouped_data)
            wrapper.report_for_course = report
    
        return wrapper
    except Exception as e:
        print(f"Error generating report: {e}")
        return wrapper
```

**Verification**:
- [ ] Report routing logic correct
- [ ] Custom report manager created (if needed)
- [ ] Reports generate successfully

---

## Cross-Repository Synchronization

### Enum Consistency Check

**Run this verification script**:

```bash
# Check enum values across all repos
grep -r "YOUR_NEW_USAGE" immersio-backend-nestjs/prisma/schema.prisma
grep -r "YOUR_NEW_USAGE" immersio-backend-nestjs/src/helpers/usage-helper.ts
grep -r "YOUR_NEW_USAGE" immersio-frontend-nextjs/src/common/enums.ts
grep -r "YOUR_NEW_USAGE" immersio-ai-service-django/activity_evaluation/enums.py
grep -r "YOUR_NEW_USAGE" adaptive-learning-django/activity_evaluation/enums.py
```

**Verification**:
- [ ] Enum value is identical in all repositories
- [ ] No typos or case differences
- [ ] All files committed to git

---

### API Contract Verification

**Test backend accepts new usage type**:

```bash
# From immersio-backend-nestjs
curl -X POST http://localhost:9090/api/courses \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -d '{
    "usage": "YOUR_NEW_USAGE",
    "title": "Test Course",
    ...
  }'
```

**Expected**: 201 Created or 200 OK

**Verification**:
- [ ] Backend accepts new usage type
- [ ] Frontend can read new usage type
- [ ] No validation errors

---

## Testing & Validation

### Unit Tests

#### Backend Tests

**File**: `immersio-backend-nestjs/src/modules/courses/test/course-validation-service.spec.ts`

```typescript
describe('Course Validation with YOUR_NEW_USAGE', () => {
    it('should validate courses with YOUR_NEW_USAGE type', async () => {
        const course = new PlainCourseDto();
        course.usage = Usage.YOUR_NEW_USAGE;
        course.title = "Test Course";
        // ... test logic
        expect(validationResult.isValid).toBe(true);
    });
    
    it('should return correct drill types for YOUR_NEW_USAGE', () => {
        const drillTypes = getDrillTypesByUsage(Usage.YOUR_NEW_USAGE);
        expect(drillTypes).toContain(DrillType.multipleChoices);
        // Verify all expected drill types from Q7
    });
});
```

**Verification**:
- [ ] Unit tests created
- [ ] All tests pass
- [ ] Edge cases covered

---

#### Frontend Tests

**File**: `immersio-frontend-nextjs/src/helper/__tests__/usage-helpers.test.ts`

```typescript
describe('Usage Helpers with YOUR_NEW_USAGE', () => {
    it('should correctly classify YOUR_NEW_USAGE', () => {
        expect(isCourse(UsageCourse.YourNewUsage)).toBe(true); // If Q4 = A
        expect(isTest(UsageCourse.YourNewUsage)).toBe(false); // If Q4 = A
    });
    
    it('should return correct translation key', () => {
        const key = getUsageTranslationKey(UsageCourse.YourNewUsage);
        expect(key).toBe('course_creator.your_new_usage');
    });
});
```

**Verification**:
- [ ] Frontend tests created
- [ ] Helper functions tested
- [ ] Tests pass

---

### Integration Tests

#### Backend Integration

**File**: `immersio-backend-nestjs/test/courses.e2e-spec.ts`

```typescript
it('should create a course with YOUR_NEW_USAGE', async () => {
    const response = await request(app.getHttpServer())
        .post('/courses')
        .set('Authorization', `Bearer ${token}`)
        .send({
            usage: Usage.YOUR_NEW_USAGE,
            title: 'Test Course',
            // ... other required fields
        })
        .expect(201);
    
    expect(response.body.usage).toBe('YOUR_NEW_USAGE');
    expect(response.body.id).toBeDefined();
});

it('should return courses filtered by YOUR_NEW_USAGE', async () => {
    const response = await request(app.getHttpServer())
        .get('/courses?usage=YOUR_NEW_USAGE')
        .set('Authorization', `Bearer ${token}`)
        .expect(200);
    
    expect(response.body.every(c => c.usage === 'YOUR_NEW_USAGE')).toBe(true);
});
```

**Verification**:
- [ ] Can create course via API
- [ ] Can retrieve course via API
- [ ] Filtering works correctly

---

### Manual UI Testing

**Frontend Testing Checklist**:

- [ ] **Course Creation**
  - [ ] Can select new usage type in course creation form
  - [ ] Correct icon displays in form
  - [ ] Translation label displays correctly
  - [ ] Form submits successfully

- [ ] **Course Library**
  - [ ] Course appears with correct icon
  - [ ] Correct label displays on card
  - [ ] Can open course view
  - [ ] Correct tabs appear (Q22)

- [ ] **Lesson Editor**
  - [ ] Can create new lesson
  - [ ] Lesson title shows/hides correctly (Q21)
  - [ ] Vocabulary section shows/hides correctly (Q25)
  - [ ] Correct activity types available (Q7)
  - [ ] Can add activities

- [ ] **Lesson Flow**
  - [ ] Lesson starts correctly
  - [ ] Activities display properly
  - [ ] Navigation works
  - [ ] End-of-session screen appears correctly
  - [ ] Can complete lesson

- [ ] **Reports** (if applicable)
  - [ ] Reports generate correctly (Q16)
  - [ ] Data displays accurately
  - [ ] CEFR levels shown/hidden correctly (Q18)

---

## Common Pitfalls

### Pitfall 1: Forgetting getDrillTypesByUsage()

**Problem**: Activities don't appear in lesson editor

**Cause**: Forgot to add case in `getDrillTypesByUsage()`

**Solution**: Always add to this function - it's mandatory

---

### Pitfall 2: Enum Value Mismatch

**Problem**: "Invalid usage type" errors

**Cause**: Different spelling/case between repositories

**Solution**: Use exact same string in all repos, verify with grep

---

### Pitfall 3: Missing Frontend Translations

**Problem**: UI shows "usage.YOUR_NEW_USAGE" instead of readable text

**Cause**: Translation key not added

**Solution**: Add to all locale files

---

### Pitfall 4: Not Running Prisma Generate

**Problem**: TypeScript errors about unknown enum value

**Cause**: TypeScript types not regenerated

**Solution**: Run `npx prisma generate` after schema changes

---

### Pitfall 5: Running Migrations Yourself

**Problem**: Database out of sync, migration conflicts

**Cause**: Ran `npx prisma migrate dev` instead of manual migration

**Solution**: NEVER run migrations - create manual migration file only

---

### Pitfall 6: Inconsistent Categorization

**Problem**: Usage type behaves unexpectedly

**Cause**: Added to some helper methods but not others

**Solution**: Systematically review ALL helper methods

---

### Pitfall 7: Missing Screen Mapping

**Problem**: "Unknown case" screen appears during lesson flow

**Cause**: Didn't map all drill types in screen selector

**Solution**: Map every drill type from Q7 in `lessonFlowActivityScreenSelect()`

---

### Pitfall 8: Not Updating Both Helper Files

**Problem**: Inconsistent behavior between backend services

**Cause**: Updated `usage-helper.ts` but not `course-usage.service.ts`

**Solution**: Update both files in backend

---

## Rollback Strategy

### If you need to remove a usage type:

#### Phase 1: Verification

1. **Check production usage**:
   ```sql
   SELECT COUNT(*) FROM Course WHERE usage = 'YOUR_NEW_USAGE';
   ```
   
2. **Ensure no active courses**: Must be zero or migrated first

#### Phase 2: Code Removal

1. **Remove from all code files** (reverse order of implementation)
2. **Remove from Prisma schema**
3. **Run `npx prisma generate`**

#### Phase 3: Database Cleanup

1. **Create migration to deprecate**:
   ```sql
   ALTER TYPE "Usage" RENAME VALUE 'YOUR_NEW_USAGE' TO 'DEPRECATED_YOUR_NEW_USAGE';
   ```

2. **After confirmed safe, remove completely** (requires careful DB work)

---

## Completion Checklist

### Backend (immersio-backend-nestjs)
- [ ] Migration file created manually (NOT executed)
- [ ] Prisma schema updated
- [ ] `npx prisma generate` run successfully
- [ ] `usage-helper.ts` updated (all functions)
- [ ] `course-usage.service.ts` updated (all methods)
- [ ] `getDrillTypesByUsage()` has case for new type
- [ ] Unit tests added
- [ ] Integration tests added
- [ ] All tests pass

### Frontend (immersio-frontend-nextjs)
- [ ] Enum added to `enums.ts`
- [ ] Translations added (all locales)
- [ ] Screen selectors updated
- [ ] Helper functions updated (all relevant)
- [ ] Icon added
- [ ] Course creation forms updated
- [ ] Unit tests added
- [ ] UI manually tested

### AI Service (immersio-ai-service-django)
- [ ] Enum added
- [ ] Utility functions updated
- [ ] Prompt templates created (if needed)
- [ ] Tests pass

### Adaptive Learning (adaptive-learning-django)
- [ ] Enum added
- [ ] Usage selection manager updated
- [ ] Behavioral methods updated
- [ ] Report routing updated (if custom)
- [ ] Tests pass

### Cross-Repository
- [ ] Enum values identical across all repos
- [ ] API accepts new usage type
- [ ] Frontend can display new usage type
- [ ] All systems synchronized

### Documentation
- [ ] This guide updated with new example
- [ ] Questionnaire answers documented
- [ ] Special behaviors documented
- [ ] Migration notes created

---

## Support & Resources

**If you encounter issues**:

1. **Check TypeScript/Python compilation errors first**
2. **Verify enum consistency across repositories**
3. **Review questionnaire answers for contradictions**
4. **Test API contracts between systems**
5. **Check git diff to ensure all files updated**

**Common Commands**:

```bash
# Backend
cd immersio-backend-nestjs
npx prisma generate
npm run test

# Frontend
cd immersio-frontend-nextjs
pnpm run build
pnpm run lint

# AI Service
cd immersio-ai-service-django
python manage.py test

# Adaptive Learning
cd adaptive-learning-django
python manage.py test
```

---

## Version History

| Version | Date | Changes |
|---------|------|---------|
| 1.0 | 2026-02-16 | Initial comprehensive guide |

---

## End of Guide

**Remember**: 
- Always ask ALL questionnaire questions upfront
- Follow implementation order strictly
- Never run database migrations yourself
- Test thoroughly at each phase
- Keep all repositories synchronized
