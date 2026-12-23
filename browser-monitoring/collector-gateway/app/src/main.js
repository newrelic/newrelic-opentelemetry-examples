const output = document.getElementById('output');

document.getElementById('fetch-button').addEventListener('click', async () => {
  const response = await fetch('/data.json');
  const data = await response.json();
  output.textContent = `Fetched: ${JSON.stringify(data)}`;
});

document.getElementById('error-button').addEventListener('click', () => {
  output.textContent = 'Threw an error. The errors instrumentation records it.';
  throw new Error('Example error from the browser');
});

document.getElementById('log-button').addEventListener('click', () => {
  console.warn('Example console warning from the browser');
  output.textContent = 'Wrote a console warning.';
});
