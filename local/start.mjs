// "npm start" shows the film without an SAP system: the class is translated to JavaScript (open-abap)
// and answers on this machine. Another port: PORT=8080 npm start
import { startServer } from './server.mjs';

try {
  const { address } = await startServer(Number(process.env.PORT ?? 2027));
  console.log(`\nThe film is waiting at ${address}  (stop with Ctrl+C)`);
} catch (error) {
  if (error.code !== 'EADDRINUSE') throw error;
  console.error(`Port ${error.port} is in use. Try another one: PORT=8080 npm start`);
  process.exit(1);
}
