# Java/Spring Boot Development Cheatsheet

## Table of Contents
- [LSP Navigation](#lsp-navigation)
- [LSP Refactoring](#lsp-refactoring)
- [Debugging (nvim-dap)](#debugging-nvim-dap)
- [Java File Creation](#java-file-creation)
- [Spring Boot Components](#spring-boot-components)
- [Bulk Scaffolding](#bulk-scaffolding)
- [Context-Aware Actions](#context-aware-actions)
- [Diagnostics](#diagnostics)
- [jdtls Commands](#jdtls-commands)

---

## LSP Navigation

| Keymap | Action |
|--------|--------|
| `gd` | Go to definition |
| `gr` | Go to references |
| `gI` | Go to implementation |
| `gy` | Go to type definition |
| `gD` | Go to declaration |
| `K` | Hover documentation |
| `<C-k>` | Signature help |

---

## LSP Refactoring

| Keymap | Action |
|--------|--------|
| `grn` | **Rename** symbol (class, method, variable) |
| `gra` | **Code Actions** menu (Extract, Move, Generate, etc.) |

> **Note:** `grn` does NOT work on packages. Use `<leader>jR` (`:JavaRenamePackage`) instead.

### Code Actions (via `gra`)
- Extract variable / constant / method
- Move class/type to different package
- Generate constructor
- Generate toString()
- Generate hashCode() and equals()
- Generate delegate methods
- Organize imports
- Add missing imports
- Override/implement methods

---

## Debugging (nvim-dap)

| Keymap | Action |
|--------|--------|
| `<leader>dt` | Toggle breakpoint |
| `<leader>dc` | Continue debugging |
| `<F5>` | Start/Continue debug |
| `<F1>` | Step into |
| `<F2>` | Step over |
| `<F3>` | Step out |
| `<F7>` | Toggle DAP UI |
| `<leader>b` | Toggle breakpoint |
| `<leader>B` | Set conditional breakpoint |

---

## jdtls Refactoring

**Prefix:** `<leader>j`

| Keymap | Action |
|--------|--------|
| `<leader>jo` | Organize imports |
| `<leader>jv` | Extract variable |
| `<leader>jC` | Extract constant |
| `<leader>jm` | Extract method (visual mode) |
| `<leader>jt` | Test nearest method |
| `<leader>jT` | Test class |
| `<leader>ju` | Update project config |

---

## Java File Creation

**Prefix:** `<leader>j`

| Keymap | Command | Creates |
|--------|---------|---------|
| `<leader>jc` | `:JavaNewClass` | Java class |
| `<leader>ji` | `:JavaNewInterface` | Java interface |
| `<leader>je` | `:JavaNewEnum` | Java enum |
| `<leader>jr` | `:JavaNewRecord` | Java record |
| `<leader>ja` | `:JavaNewAnnotation` | Java annotation |
| `<leader>jx` | `:JavaNewException` | Java RuntimeException |
| `<leader>jX` | `:JavaNewCheckedException` | Java checked Exception |
| `<leader>jp` | `:JavaNewPackage` | New package (directory) |
| `<leader>jR` | `:JavaRenamePackage` | **Rename package** (full refactoring) |

### Package Rename (`<leader>jR`)

Renames a Java package with **full refactoring**:
- Moves the directory to new location
- Updates `package` declarations in all moved files
- Updates `import` statements across entire project (main + test)
- Cleans up empty parent directories
- Refreshes jdtls workspace

> **Note:** `grn` (LSP rename) doesn't work on packages - use this instead!

---

## Spring Boot Components

**Prefix:** `<leader>sb`

| Keymap | Command | Creates |
|--------|---------|---------|
| `<leader>sbc` | `:SpringNewController` | `@RestController` with `@RequiredArgsConstructor` |
| `<leader>sbs` | `:SpringNewService` | `@Service` with `@RequiredArgsConstructor` |
| `<leader>sbS` | `:SpringNewServiceInterface` | Service interface |
| `<leader>sbi` | `:SpringNewServiceImpl` | `@Service` implementing an interface |
| `<leader>sbr` | `:SpringNewRepository` | `@Repository` with `JpaRepository<Entity, Long>` |
| `<leader>sbe` | `:SpringNewEntity` | `@Entity` with Lombok (`@Getter`, `@Setter`, etc.) |
| `<leader>sbd` | `:SpringNewDTO` | DTO with `@Data` |
| `<leader>sbg` | `:SpringNewConfig` | `@Configuration` class |
| `<leader>sbo` | `:SpringNewComponent` | `@Component` with `@RequiredArgsConstructor` |

### Service Interface + Implementation Pattern

1. Create interface: `<leader>sbS` → `UserService`
2. Open the interface file
3. Create implementation: `<leader>sbi` → auto-detects interface, creates `UserServiceImpl`

---

## Bulk Scaffolding

**Prefix:** `<leader>sb`

| Keymap | Command | Creates |
|--------|---------|---------|
| `<leader>sbf` | `:SpringScaffold` | **Full CRUD** for one entity (6 files) |
| `<leader>sbm` | `:SpringScaffoldMultiple` | **Multiple entities** at once |
| `<leader>sbD` | `:SpringNewDTOs` | Request + Response DTOs pair |

### Full Scaffold (`<leader>sbf`) Creates:
```
entity/User.java           - @Entity with Lombok
repository/UserRepository.java - JpaRepository<User, Long>
service/UserService.java   - @Service
controller/UserController.java - @RestController
dto/request/UserRequest.java   - Request DTO
dto/response/UserResponse.java - Response DTO
```

### Multiple Scaffold (`<leader>sbm`)
Enter comma-separated names: `User,Product,Order`
Creates 6 files × 3 = **18 files** instantly!

---

## Context-Aware Actions

| Keymap | Command | Action |
|--------|---------|--------|
| `<leader>sbR` | `:SpringRepoForEntity` | Create Repository for **current Entity file** |

### How `<leader>sbR` Works:
1. Detects if current file is a JPA Entity (`@Entity` + `@Id`)
2. Auto-detects repository package pattern in project
3. Shows editable prompt with smart default
4. Creates repository with proper Entity import
5. If exists → opens existing file directly

---

## Diagnostics

| Keymap | Action |
|--------|--------|
| `[d` | Go to previous diagnostic |
| `]d` | Go to next diagnostic |
| `<leader>q` | Open all diagnostics in quickfix |
| `<leader>sd` | Search diagnostics (Telescope) |
| `<C-W>d` | Show diagnostic float at cursor |

---

## jdtls Commands

| Command | Action |
|---------|--------|
| `:JdtCompile` | Compile project |
| `:JdtCompile full` | Full compile |
| `:JdtUpdateConfig` | Refresh project config (after pom.xml changes) |
| `:JdtSetRuntime` | Change Java runtime |
| `:JdtRestart` | Restart jdtls |
| `:JdtBytecode` | Show bytecode of current file |
| `:JdtJshell` | Open JShell with project classpath |

---

## Quick Reference Card

```
╔═══════════════════════════════════════════════════════════════╗
║                 JAVA DEVELOPMENT CHEAT SHEET                  ║
╠═══════════════════════════════════════════════════════════════╣
║ REFACTORING:                                                  ║
║   grn          Rename (symbol, class, package)                ║
║   gra          Code actions (extract, move, generate)         ║
╠═══════════════════════════════════════════════════════════════╣
║ CREATE FILES:                    SPRING BOOT:                 ║
║   <leader>jc   New Class         <leader>sbc  New Controller  ║
║   <leader>ji   New Interface     <leader>sbs  New Service     ║
║   <leader>je   New Enum          <leader>sbr  New Repository  ║
║   <leader>jr   New Record        <leader>sbe  New Entity      ║
║   <leader>ja   New Annotation    <leader>sbd  New DTO         ║
║   <leader>jp   New Package       <leader>sbg  New Config      ║
╠═══════════════════════════════════════════════════════════════╣
║ BULK SCAFFOLDING:                                             ║
║   <leader>sbf  Full CRUD (Entity+Repo+Service+Ctrl+DTOs)      ║
║   <leader>sbm  Multiple entities (comma-separated)            ║
║   <leader>sbD  Request + Response DTOs                        ║
║   <leader>sbR  Repository for current Entity                  ║
╠═══════════════════════════════════════════════════════════════╣
║ DEBUG:                                                        ║
║   <leader>dt   Toggle breakpoint                              ║
║   <leader>dc   Continue                                       ║
║   <F5>         Start/Continue                                 ║
╠═══════════════════════════════════════════════════════════════╣
║ NAVIGATION:                                                   ║
║   gd           Go to definition                               ║
║   gr           Go to references                               ║
║   gI           Go to implementation                           ║
║   K            Hover docs                                     ║
╚═══════════════════════════════════════════════════════════════╝
```

---

## Generated Templates

### Entity (with Lombok)
```java
@Entity
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@Table(name = "user")
public class User {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
}
```

### Repository (with Entity import)
```java
import com.example.entity.User;
import org.springframework.data.jpa.repository.JpaRepository;

@Repository
public interface UserRepository extends JpaRepository<User, Long> {
}
```

### Service (with Lombok DI)
```java
@Service
@RequiredArgsConstructor
public class UserService {
    private final UserRepository userRepository; // Auto-injected!
}
```

### Controller (with Lombok DI)
```java
@RestController
@RequestMapping("/api")
@RequiredArgsConstructor
public class UserController {
    private final UserService userService; // Auto-injected!
}
```

### DTOs (Java Records)
```java
// Request
public record UserRequest() {}

// Response  
public record UserResponse() {}
```
