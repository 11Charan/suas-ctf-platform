
import { Shield, Terminal, Trophy, Info } from "lucide-react";

export default function Navbar() {
  return (
    <nav className="navbar">
      <div className="nav-inner">
        <a href="/" className="brand">
          <div className="brand-icon">
            <Shield size={22} />
          </div>
          <div>
            <span className="brand-name">SUASCTF</span>
            <span className="brand-subtitle">OPERATION MOLE</span>
          </div>
        </a>

        <div className="nav-links">
          <a href="/" className="nav-link active">
            <Terminal size={16} />
            Challenges
          </a>
          <a href="#about" className="nav-link">
            <Info size={16} />
            About
          </a>
        </div>
      </div>
    </nav>
  );
}
