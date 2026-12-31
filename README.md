# New Year's Greeting 2027

![The swarm turns into ABAP code](media/preview.jpg)

**ABAP:** computes the flight of the swarm, the camera, the timing and the notes of the music  
**Browser / graphics card:** draws the lights, sky and water, and plays the sound

## Run on an SAP system

1. Clone the repo with abapGit
2. Activate the HTTP service `ZNEW_YEAR_GREETING` in transaction `UCON_HTTP_SERVICES`
3. Go to `https://<host>:<port>/sap/bc/http/sap/znew_year_greeting`

Only tested on the ABAP Cloud Developer Trial 2025 (ABAP Platform 2025).

## Run locally

Node.js 24 or newer

```
npm install
npm start
```

Go to http://localhost:2027/
