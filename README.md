# Multi-Account CRUD: User-Based Access Control (UBAC) Act 3

## Members
- Sajorne, Chrystie Rae
- Vincoy, Claire Dane

## Tech Stack

- **Frontend:** Flutter
- **Backend:** Firebase
- **Database:** Cloud Firestore
- **Authentication:** Firebase Authentication

**Flutter** was chosen for the application because it provides a straightforward structure for building the user interface and is relatively easy to learn and integrate. Its documentation and available tutorials make it convenient to follow examples and see changes while developing the application. Flutter allows us to keep the application organized within a single project, with files separated into folders such as pages, models, and services. This made it easier for the group to manage while developing the application.

**Firebase** was chosen because it integrates with Flutter and provides managed backend services. The project uses Firebase Authentication to manage user accounts and Cloud Firestore to store and retrieve application data without requiring the team to build and maintain a separate backend server.

## Features

The application supports the following operations:

### Personal Task Management
- Create new tasks with a task name, category, priority, due date, and due time.
- View existing tasks.
- Update existing tasks.
- Delete tasks.
- Undo a recently deleted task.
- Mark tasks as completed or active.
- View tasks through a scheduled list.
- View tasks through a calendar.
- Select a date in the calendar to view tasks due on that date.

### User Account Management
- Register an account using an email address and password.
- Log in and log out.
- Maintain an authenticated session.
- View and edit profile information.
- Change account passwords.
- Request password recovery through email.

### Collaborative List Management
- Create collaborative lists.
- View collaborative lists associated with the authenticated user.
- Open a collaborative list to view its details.
- Add tasks to a collaborative list.
- View tasks associated with a collaborative list.
- Distinguish personal tasks from collaborative tasks.

## How to Run Locally

### Prerequisites

Make sure the following are installed:

- Flutter SDK
- Git
- Android Studio or another suitable Flutter development environment
- A device or emulator capable of running Flutter applications

### Setup

1. Clone the repository:

```bash
git clone https://github.com/cdvincoy/cmsc128-Lab1_CRUD_Sajorne_Vincoy
```

2. Navigate to the Flutter project directory:

```bash
cd cmsc128-Lab1_CRUD_Sajorne_Vincoy/todo_list
```

3. Install the project dependencies:

```bash
flutter pub get
```

4. Run the application:

```bash
flutter run
```

### Firebase Configuration

This project uses Firebase Authentication and Cloud Firestore. A valid Firebase configuration is required to run the application.

The application initializes Firebase before displaying its screens. The Firebase configuration is handled through the project's Firebase configuration files.

A developer running the project must have access to the appropriate Firebase project configuration.

## CRUD / Data Operations

The application's database operations are implemented in the following files:

- `lib/service/tasks_actions.dart`
- `lib/service/category_actions.dart`
- `lib/service/list_actions.dart`
- `lib/service/auth_service.dart`

The application uses the `cloud_firestore` Flutter package to communicate with Cloud Firestore.

### Task Operations

The `TasksActions` service handles task-related operations.

| Operation | Method | Description |
|---|---|---|
| Create | `createTask()` | Adds a new task to Firestore. |
| Read | `readTasks()` | Retrieves the authenticated user's personal tasks. |
| Read | `readCollaborativeTasks()` | Retrieves tasks belonging to a collaborative list. |
| Update | `updateTask()` | Updates an existing task. |
| Delete | `deleteTask()` | Deletes an existing task. |
| Complete | `completeTask()` | Changes a task's completion status. |

The application also provides an undo option after deleting a task. The deleted task can be restored through the application's undo functionality.

### Personal Tasks

Personal tasks are associated with their creator through the `ownerUid` field.

When retrieving personal tasks, the application filters the task records using the authenticated user's UID. Personal tasks are also distinguished by having a null `listId`.

### Collaborative Tasks

Collaborative tasks are associated with a collaborative list through the `listId` field.

The application retrieves collaborative tasks using their corresponding list ID. Access to these tasks is restricted through membership checks in the application and Firestore Security Rules.

### Category Operations

The `CategoryActions` service handles category-related database operations.

Categories are used to organize tasks. The application supports default categories and user-owned categories.

### Collaborative List Operations

The `ListActions` service handles collaborative list operations.

| Method | Description |
|---|---|
| `createList()` | Creates a collaborative list. |
| `readMyLists()` | Retrieves collaborative lists accessible to the current user. |
| `getList()` | Retrieves a specific collaborative list. |
| `watchList()` | Listens for changes to a collaborative list. |

## Project Structure

The Flutter application is organized into separate folders to make the code easier to maintain and understand.

```text
todo_list/
├── lib/
│   ├── helper_functions/
│   │   └── category_method.dart
│   │
│   ├── models/
│   │   ├── categories.dart
│   │   ├── collaborative_list.dart
│   │   └── task.dart
│   │
│   ├── pages/
│   │   ├── add_task.dart
│   │   ├── create_list.dart
│   │   ├── edit_profile.dart
│   │   ├── edit_task.dart
│   │   ├── list_details.dart
│   │   ├── login.dart
│   │   ├── onboard.dart
│   │   ├── profile_page.dart
│   │   ├── signup.dart
│   │   └── tasks.dart
│   │
│   ├── router/
│   │   └── app_router.dart
│   │
│   ├── service/
│   │   ├── auth_service.dart
│   │   ├── category_actions.dart
│   │   ├── list_actions.dart
│   │   └── tasks_actions.dart
│   │
│   ├── theme/
│   │   └── colors.dart
│   │
│   ├── firebase_options.dart
│   └── main.dart
│
└── test/
```

### Main Components

- `models/` – Contains the data models used by the application, including tasks, categories, and collaborative lists.
- `pages/` – Contains the application's screens and user interface.
- `helper_functions/` – Contains reusable helper methods.
- `router/app_router.dart` – Handles application navigation and routes.
- `service/auth_service.dart` – Handles authentication-related operations.
- `service/tasks_actions.dart` – Handles task operations with Firestore.
- `service/category_actions.dart` – Handles category operations.
- `service/list_actions.dart` – Handles collaborative list operations.
- `theme/colors.dart` – Contains application color and theme definitions.
- `main.dart` – Initializes and starts the Flutter application.
- `firebase_options.dart` – Contains Firebase configuration generated for the application.

## Database Schema

The application uses Cloud Firestore to store user information, tasks, categories, and collaborative lists.

### Collections

The application uses the following Firestore collections:

| Collection | Purpose |
|---|---|
| `users` | Stores user profile information. |
| `usernames` | Stores username lookup records. |
| `emails` | Stores email lookup records. |
| `tasks` | Stores personal and collaborative tasks. |
| `categories` | Stores default and user-created categories. |
| `lists` | Stores collaborative list information. |

### Users

Each registered user has a unique Firebase Authentication UID.

The corresponding user profile is stored in the `users` collection, using the user's UID as the document ID.

Example:

```text
users/
  {userId}/
    username
    email
```

Firebase Authentication manages the user's credentials, while Cloud Firestore stores profile information.

### Tasks

Task records are stored in the `tasks` collection. Each task has an `ownerUid` field that identifies the user who created it.

Example relationship:

```text
tasks/
  {taskId}/
    ownerUid
    title
    category
    priority
    dueDate
    timeCreated
    isCompleted
    listId
```

The `ownerUid` field connects a task to its creator.

The `listId` field identifies whether the task belongs to a collaborative list.

- A null `listId` indicates a personal task.
- A non-null `listId` identifies the collaborative list associated with the task.

### Collaborative Lists

Collaborative list records are stored in the `lists` collection.

Example:

```text
lists/
  {listId}/
    name
    ownerUid
    memberUids
    createdAt
```

The fields have the following purposes:

- `name` – Name of the collaborative list.
- `ownerUid` – UID of the user who created and owns the list.
- `memberUids` – Array containing the UIDs of users who belong to the list.
- `createdAt` – Date and time when the list was created.

### Relationship Between Users, Tasks, and Lists

The application uses Firebase Authentication UIDs to associate user accounts with their data.

The relationships are:

1. A user can own multiple personal tasks.
2. Each task has an `ownerUid` identifying its creator.
3. A personal task has a null `listId`.
4. A collaborative task has a `listId` referencing its collaborative list.
5. A collaborative list has an owner and a list of member UIDs.
6. Users who belong to a collaborative list can access its associated tasks, subject to the Firestore Security Rules.

This structure allows the application to distinguish personal tasks from collaborative tasks while maintaining ownership information.

## Authentication and User Account Management

### Authentication Approach

The application uses Firebase Authentication to manage user accounts and authentication.

Firebase Authentication manages:

- User identity.
- Email and password authentication.
- Authentication state.
- Login and logout.
- Password changes and recovery.

Cloud Firestore manages:

- Username.
- Email address.
- User profile information.
- Tasks and categories.
- Collaborative lists.

The user's Firebase Authentication UID is used to identify the corresponding user profile and associate the user's data with their account.

### Registration

Users can create an account using an email address and password.

The registration process:

- Requires the necessary account information.
- Validates the submitted input.
- Checks whether the password and confirmation match.
- Creates the account through Firebase Authentication.
- Stores the user's profile information in Cloud Firestore.

### Login

Users sign in using their registered credentials through Firebase Authentication.

Firebase verifies the credentials and reports whether authentication succeeds or fails.

### Logout

Users can log out through the Profile page.

The application asks for confirmation before signing out. Once confirmed, Firebase Authentication signs the user out and the application returns to the unauthenticated flow.

### Session Persistence

The application uses Firebase Authentication's `authStateChanges()` listener to determine whether a user is currently authenticated.

This allows the application to display the appropriate screens depending on the authentication state.

The authenticated session persists across application restarts until the user signs out or the authentication session otherwise ends.

### Profile Management

Authenticated users can view their profile information through the Profile page.

The profile information is retrieved from Cloud Firestore. Users can also access the Edit Profile page to update supported profile information.

### Password Recovery

The login screen provides a password recovery option.

Users can enter their registered email address to request a password recovery link through Firebase Authentication.

Passwords are managed by Firebase Authentication and are not stored as plaintext in Cloud Firestore.

## Authentication and User-Based Access Control (UBAC)

### What is UBAC?

User-Based Access Control (UBAC) is an access control approach in which permissions are determined based on the identity of the authenticated user.

In this application, UBAC ensures that users can access only the tasks and collaborative lists they are authorized to access.

The application uses Firebase Authentication to identify the current user and Cloud Firestore Security Rules to enforce access permissions.

### Authentication vs. Authorization

Authentication and authorization have different responsibilities:

- **Authentication** determines who the user is.
- **Authorization** determines whether the authenticated user is allowed to perform a particular operation.

Firebase Authentication handles authentication, while Firestore Security Rules enforce authorization for database operations.

### Ownership Verification

Each task contains an `ownerUid` field.

The application compares the task's owner UID with the UID of the currently authenticated user.

The corresponding Firestore Security Rules use the following condition:

```javascript
resource.data.ownerUid == request.auth.uid
```

This checks whether the owner of the existing task matches the authenticated user making the request.

For personal tasks, the application also checks that the task's `listId` is null.

The corresponding helper function is:

```javascript
function ownsPersonalTask() {
  return isSignedIn()
    && resource.data.ownerUid == request.auth.uid
    && resource.data.get('listId', null) == null;
}
```

The function checks three conditions:

1. The user must be signed in.
2. The task's `ownerUid` must match the authenticated user's UID.
3. The task must be a personal task, meaning its `listId` is null.

All three conditions must be satisfied before the task is considered accessible through this personal-task ownership check.

### Collaborative List Membership Verification

Collaborative tasks are accessed through list membership rather than personal-task ownership alone.

The application uses the `memberUids` field of a collaborative list to identify its members.

The Firestore Security Rules check whether the authenticated user's UID exists in the list's member array.

This prevents users who do not belong to a collaborative list from accessing its associated tasks.

### Firestore Security Rules

Firestore Security Rules provide database-level authorization.

The rules control operations such as:

- Reading documents.
- Creating documents.
- Updating documents.
- Deleting documents.

The rules independently validate access requests, even if a user attempts to bypass the application's user interface.

The application uses ownership checks for personal tasks and membership checks for collaborative tasks.

### Protection Against Unauthorized Access

For example, if Account A attempts to access a personal task created by Account B:

1. Account A authenticates through Firebase Authentication.
2. Account A attempts to retrieve or modify Account B's task.
3. Firestore Security Rules compare the task's `ownerUid` with Account A's authenticated UID.
4. The UIDs do not match.
5. The request is denied by Firestore Security Rules.

This prevents users from accessing another user's personal task without authorization.

### Frontend and Backend Responsibilities

The frontend and backend have different responsibilities in implementing UBAC.

- `pages/tasks.dart` displays the appropriate tasks and provides the user interface.
- `service/tasks_actions.dart` handles task operations and applies application-level ownership and membership checks.
- Firestore Security Rules enforce authorization at the database level.

Frontend filtering alone is not sufficient to secure the database. The Firestore Security Rules provide the actual database-level protection.

## Example Firebase Operations and Ownership Checks

The application uses Firestore SDK operations rather than a custom REST API.

The following table shows examples of the equivalent database operations.

| Operation | Service Method | Ownership or Membership Check |
|---|---|---|
| Read personal tasks | `readTasks()` | Filters tasks using the authenticated user's UID. |
| Create task | `createTask()` | Uses the authenticated user's UID as `ownerUid`. |
| Update task | `updateTask()` | Checks task ownership or collaborative list membership. |
| Delete task | `deleteTask()` | Checks task ownership or collaborative list membership. |
| Read collaborative tasks | `readCollaborativeTasks()` | Checks access to the associated list. |
| Read collaborative lists | `readMyLists()` | Retrieves lists accessible to the current user. |

The Firestore Security Rules independently verify these permissions before allowing the corresponding database operation.

## Security Practices

The application follows these security practices:

- Firebase Authentication manages user credentials.
- Passwords are not stored as plaintext in Cloud Firestore.
- Each registered user has a unique Firebase Authentication UID.
- User profile records are associated with their respective UIDs.
- Personal tasks contain an `ownerUid` field.
- Collaborative tasks are associated with a collaborative list through `listId`.
- Firestore Security Rules verify task ownership and list membership.
- Updates preserve the task's original `ownerUid` and `listId`.
- Unauthorized database operations are denied by Firestore Security Rules.
- The application separates authentication from authorization.

## Activity 1 and Activity 2 Integration

Activity 1 focused on the initial task management application, including the creation, retrieval, updating, and deletion of tasks.

Activity 2 introduced user authentication and account management through Firebase Authentication and Cloud Firestore.

The integration combined the task management functionality from Activity 1 with the authentication and user account functionality from Activity 2.

The resulting application associates tasks with authenticated users through Firebase Authentication UIDs.

### Branch and Merge Strategy

The integration process involved combining the task management features with the authentication and user account features.

### Conflicts Resolved

- Firebase initialization and configuration.
- Authentication state and application navigation.
- Task retrieval and user ownership.
- Firestore collection structure.
- Integration of the task screens with authenticated user sessions.

The final implementation connects the authenticated user to the appropriate task records and applies ownership-based access control.

Firebase Authentication and Cloud Firestore have separate responsibilities.

Firebase Authentication manages:
- user identity
- email/password changes
- authentication state
- login and logout

Cloud Firestore manages:
- username
- email address
- other data associated with the user (tasks later)

The user's Firebase Authentication UID is used as the document ID for the corresponding Firestore user record.

### Database Inspection

User account records can be inspected through the Firebase Console's Cloud Firestore database interface.
The users collection contains the profile information associated with each registered account. Passwords are not visible in these Firestore documents because password credentials are managed by Firebase Authentication.

User account and task records can be inspected through the Firebase Console's Cloud Firestore database interface.

The database viewer allows developers to examine the documents stored in collections such as:

- `users`
- `tasks`
- `lists`
- `categories`

Firebase Authentication manages passwords and authentication credentials. These credentials are not stored as plaintext in the Firestore user documents.

The database viewer can be used during the demonstration to inspect the records of two existing user accounts and verify the ownership fields associated with their tasks.

## Conclusion

The application combines task management, user authentication, and user-based access control using Flutter and Firebase.

Firebase Authentication identifies the user, Cloud Firestore stores application data, and Firestore Security Rules enforce access permissions.

By associating tasks with authenticated user UIDs and checking collaborative list membership, the application ensures that users can access only the resources they are authorized to use.
