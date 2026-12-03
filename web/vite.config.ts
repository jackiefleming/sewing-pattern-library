import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

// Relative base: works on GitHub Pages under any repo name (the app uses a hash router).
export default defineConfig({
  base: './',
  plugins: [react()],
});
