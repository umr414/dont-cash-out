# Web setup

The browser loads the bundled [PeerJS 1.5.5](https://github.com/peers/peerjs/tree/2d4605470188777e15be4ea47354cf9732b5c394) client only for online rooms. The Android host uses its own local socket and does not load this script.

Source is `package/dist/peerjs.min.js` from the [published npm archive](https://registry.npmjs.org/peerjs/-/peerjs-1.5.5.tgz), with the source map comment removed. The archive's integrity is `sha512-viMUCPDL6CSfOu0ZqVcFqbWRXNHIbv2lPqNbrBIjbFYrflebOjItJ4hPfhjnuUCstqciHVu9vVJ7jFqqKi/EuQ==`.

[License notices](../../licenses/peerjs.txt) cover PeerJS, peerjs-js-binarypack 2.1.0, eventemitter3 4.0.7, webrtc-adapter 9.0.1 and sdp 3.2.0, as identified by the distribution map and upstream lockfile.
