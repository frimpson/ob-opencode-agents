# Timeout Configuration for Lesson QA Feature

## Overview

The Lesson QA feature involves AI processing which can take a significant amount of time. Proper timeout configuration is essential to ensure a good user experience while allowing sufficient time for the AI to complete its analysis.

## Current Timeout Settings

### Frontend (immersio-frontend-nextjs)
- **File**: `src/services/lesson-content.api.ts`
- **Function**: `requestLessonQA`
- **Timeout**: 300,000ms (5 minutes)
- **Purpose**: Allows sufficient time for the complete round trip including network latency

### Backend (immersio-backend-nestjs)
- **File**: `src/modules/lesson-content/services/lesson-quality-assurance.service.ts`
- **Function**: `runLessonQA` -> `proxyService.proxyServiceAIWithWaitHaveResponse`
- **Timeout**: 180,000ms (3 minutes)
- **Purpose**: Allows time for the Django AI service to process the lesson content

## Rationale

The frontend timeout is set to be longer than the backend timeout to account for:
1. Network latency between frontend and backend
2. Network latency between backend and Django AI service
3. Additional processing time in the backend before and after the AI call
4. Buffer time to prevent premature timeout errors

## Configuration Guidelines

When adjusting timeouts, ensure that:
1. Frontend timeout > Backend timeout
2. Backend timeout > Expected AI processing time
3. Consider user experience - timeouts that are too long can appear as hanging requests
4. Consider server resources - very long timeouts can tie up connections

## Monitoring

Timeout errors should be monitored and logged appropriately to identify if adjustments are needed.