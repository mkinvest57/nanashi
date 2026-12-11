# Nanashi design sources

Obsidian is a native SwiftUI adaptation of the retrieved Graphite Mono theme and 20 new distinct 21st component designs. Nine earlier source primitives remain in use. Source IDs, authors, bundles, destination files and material changes are recorded in `sources.json`; build and native QA evidence belongs in `design.json`.

The reference TSX is not shipped as an embedded web app. Real routes, data, validation, offline behavior and original storage identifiers are retained. The upstream NOOP license and credits remain intact.

| 21st source | Native role |
| --- | --- |
| [Orbit Sweep gradient](https://21st.dev/@shixuanaa11/components/orbit-sweep-gradient) · 26854 · @shixuanaa11 | conic primary panel |
| [Focus Frame Border](https://21st.dev/@shadcnspace/components/shine-border-06) · 29885 · @shadcnspace | primary score focus corners |
| [Radial Chart](https://21st.dev/@arihantcodes_1f7b8c4d/components/radial-chart) · 28963 · @arihantcodes_1f7b8c4d | concentric Charge Effort Rest tracks |
| [Stats Card](https://21st.dev/@kavikatiyar/components/stats-card-1) · 7841 · @kavikatiyar | detailed metric tiles and bars |
| [Health Stat Card](https://21st.dev/@ruixen.ui/components/health-stat-card) · 8617 · @ruixen.ui | three recovery vital columns |
| [Activity Card](https://21st.dev/@kokonutd/components/activity-card) · 1375 · @kokonutd | latest activity card |
| [Orbit Rotation](https://21st.dev/@karthikmudunuri/components/orbit-rotation) · 18010 · @karthikmudunuri | welcome orbital identity and icon composition |
| [Orbital Letters](https://21st.dev/@arihantcodes_1f7b8c4d/components/orbital-letters) · 19169 · @arihantcodes_1f7b8c4d | Nanashi wordmark |
| [Onboarding Stepper Progress](https://21st.dev/@shadcnspace/components/progress-02) · 19143 · @shadcnspace | onboarding step progress |
| [Onboarding Timeline](https://21st.dev/@ephraimduncan/components/onboarding-06) · 29486 · @ephraimduncan | onboarding promises timeline |
| [Floating Label](https://21st.dev/@ddoemonn/components/floating-label) · 23565 · @ddoemonn | focused workout and marker fields |
| [Slider](https://21st.dev/@kuratlielia/components/slider) · 35040 · @kuratlielia | appearance and coefficient sliders |
| [Reshaped Radio](https://21st.dev/@reshaped/components/reshaped-radio) · 17933 · @reshaped | exclusive appearance and unit choices |
| [Notice Alert](https://21st.dev/@corr/components/notice-alert) · 19366 · @corr | truthful loaded-empty notices |
| [Sync Status Toast](https://21st.dev/@shadcnspace/components/sonner-05) · 19146 · @shadcnspace | source connection and sync card |
| [Drawer](https://21st.dev/@wensity/components/drawer) · 31360 · @wensity | native mobile sheet presentation |
| [Expandable Card](https://21st.dev/@kuratlielia/components/expandable-card) · 35717 · @kuratlielia | expandable advanced settings |
| [Command Menu with Global Search](https://21st.dev/@ephraimduncan/components/command-menu-04) · 27378 · @ephraimduncan | local search across 27 More routes |
| [Command Menu](https://21st.dev/@serafimcloud/components/command-menu) · 23173 · @serafimcloud | expandable quick-actions pill |
| [Heat Calendar](https://21st.dev/@ssychui/components/heat-calendar) · 30542 · @ssychui | pinned mobile calendar week |

Native adaptations replace browser hover, DOM motion and library dependencies with SwiftUI controls, static vector layers and finite springs. Semantic health colors are retained. The calendar shows real daily recovery rather than summing scores as transaction counts. Large text, focus, enabled states and native keyboard handling are preserved.

Shadcn Space and Kuratli source notices are saved in `licenses/` and included in the StrandDesign resource bundle. The caches retain the actual component and demo code used for the adaptations.

Current verification: final iOS Simulator, signed iOS and macOS builds succeeded. The design suite passed 134 tests, the decimal parser 68 cases, local search 8 checks and calendar selection 12 checks. Fourteen actual Obsidian screenshots were reviewed in light/dark appearances, including large text and honest empty states. Scope and limits are recorded in `design.json`; GUI interactions and iOS16 runtime appearance are not claimed as verified. Nanashi 12.1.0 (build 437) was installed and normally launched on iPhone13; its process was confirmed still running. Earlier Amber QA is historical only (`history/amber-final.json`).

The violet palette was rejected by the user. Obsidian adopts [Graphite Mono](https://21st.dev/@serafimcloud/themes/graphite-mono): neutral backgrounds, silver selection on the graphite dock, and source foreground pairs. Medical status colors retain their meanings. The theme is excluded from the count of 20 new components.

### Live heart rate on the Lock Screen and Dynamic Island

Nanashi uses the primary measurement and two score arcs from [Vitals Widget](https://21st.dev/@emiralbayrak038/components/vitals-widget), the inline time series and endpoint from [Sparkline](https://21st.dev/@appica-dev/components/sparkline), and the compact-to-expanded hierarchy of [Dynamic Island](https://21st.dev/@educalvolpz/components/dynamic-island). The native WidgetKit views only draw observed readings. ActivityKit controls the transition and marks interrupted streams stale.
