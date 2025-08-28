import { Routes, Route, Navigate } from "react-router-dom";
import Home from "./views/public/home/home";
// Import komponen Dashboard dan Register
import Dashboard from "./views/public/home/dashboard"; // sesuaikan path
import Register from "./views/public/home/register";   // sesuaikan path

export default function App() {
  return (
    <Routes>
      <Route path="/" element={<Home />} />
      <Route path="/dashboard" element={<Dashboard />} />
      <Route path="/register" element={<Register />} />
    </Routes>
  );
}