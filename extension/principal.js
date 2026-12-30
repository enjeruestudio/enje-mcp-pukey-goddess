'use strict';
const { StdioServerTransport } = require('@modelcontextprotocol/sdk/server/stdio.js');
const { Puerta } = require('./puerta.js');
const { crearServidor } = require('./servidor.js');
crearServidor(new Puerta(), require('./juego.js')).connect(new StdioServerTransport());
