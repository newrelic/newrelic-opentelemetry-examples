import { startBrowserSdk } from '@opentelemetry/browser-sdk';
import { browserDetector } from '@opentelemetry/browser-sdk/browser-detector';
import {
  createDefaultSessionIdGenerator,
  createLocalStorageSessionStore,
  createSessionLogRecordProcessor,
  createSessionManager,
  createSessionSpanProcessor,
} from '@opentelemetry/browser-sdk/session';
import { ConsoleInstrumentation } from '@opentelemetry/browser-instrumentation/experimental/console';
import { DocumentLoadInstrumentation } from '@opentelemetry/browser-instrumentation/experimental/document-load';
import { ErrorsInstrumentation } from '@opentelemetry/browser-instrumentation/experimental/errors';
import { FetchInstrumentation } from '@opentelemetry/browser-instrumentation/experimental/fetch';
import { NavigationTimingInstrumentation } from '@opentelemetry/browser-instrumentation/experimental/navigation-timing';
import { UserActionInstrumentation } from '@opentelemetry/browser-instrumentation/experimental/user-action';
import { WebVitalsInstrumentation } from '@opentelemetry/browser-instrumentation/experimental/web-vitals';

// The gateway you operate. The browser sends OTLP here with no New Relic key;
// the Collector behind the gateway adds the key before exporting to New Relic.
const gatewayUrl =
  import.meta.env.VITE_OTLP_GATEWAY_URL ?? 'http://localhost:4318';

// Sessions correlate the traces and logs from one visitor's activity.
const sessionManager = createSessionManager({
  sessionIdGenerator: createDefaultSessionIdGenerator(),
  sessionStore: createLocalStorageSessionStore(),
  maxDuration: 4 * 60 * 60, // 4 hours
  inactivityTimeout: 30 * 60, // 30 minutes
});
await sessionManager.start();

startBrowserSdk({
  serviceName: 'browser-example',
  serviceVersion: '1.0.0',
  resourceDetectors: [browserDetector],
  traces: {
    // Session processors must come before the export processor, which the SDK
    // appends because exportConfig is set.
    processors: [createSessionSpanProcessor(sessionManager)],
    exportConfig: { url: `${gatewayUrl}/v1/traces` },
  },
  logs: {
    processors: [createSessionLogRecordProcessor(sessionManager)],
    exportConfig: { url: `${gatewayUrl}/v1/logs` },
  },
  instrumentations: [
    // Span-based: a span for the page load, and one span per fetch request.
    new DocumentLoadInstrumentation(),
    new FetchInstrumentation(),
    // Event-based: these emit events as OpenTelemetry log records.
    new NavigationTimingInstrumentation(),
    new WebVitalsInstrumentation(),
    new UserActionInstrumentation(),
    new ErrorsInstrumentation(),
    new ConsoleInstrumentation(),
  ],
});
