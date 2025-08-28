import React, { useState, useEffect, useRef } from 'react';
import { useCurrentAccount, ConnectButton, useDisconnectWallet } from '@mysten/dapp-kit';
import { User, LogOut } from 'lucide-react';
import { Link } from 'react-router-dom';
import BackgroundImage from '/background.webp';

const Home = () => {
  const account = useCurrentAccount();
  const { mutate: disconnect } = useDisconnectWallet();
  const [isDropdownOpen, setIsDropdownOpen] = useState(false);
  const [isLoading, setIsLoading] = useState(false);
  const [hasHealthCard, setHasHealthCard] = useState(null);
  const dropdownRef = useRef(null);

  // Function to check if user has NFT Health Card
  const checkHealthCard = async (walletAddress) => {
    setIsLoading(true);
    try {
      // Simulate API call to check for health card NFT
      await new Promise(resolve => setTimeout(resolve, 2000));
      
      // Mock response - in real implementation, query the blockchain
      const mockHasCard = Math.random() > 0.5; // Random for demo
      setHasHealthCard(mockHasCard);
    } catch (error) {
      console.error('Error checking health card:', error);
      setHasHealthCard(false);
    } finally {
      setIsLoading(false);
    }
  };

  // Check health card when wallet connects
  useEffect(() => {
    if (account) {
      checkHealthCard(account.address);
    } else {
      setHasHealthCard(null);
      setIsLoading(false);
    }
  }, [account]);

  const handleLogout = () => {
    disconnect();
    setIsDropdownOpen(false);
    setHasHealthCard(null);
  };

  const toggleDropdown = (e) => {
    e.stopPropagation();
    setIsDropdownOpen((prev) => !prev);
  };

  useEffect(() => {
    const handleClickOutside = (event) => {
      if (dropdownRef.current && !dropdownRef.current.contains(event.target)) {
        setIsDropdownOpen(false);
      }
    };
    document.addEventListener('mousedown', handleClickOutside);
    return () => document.removeEventListener('mousedown', handleClickOutside);
  }, []);

  return (
    <div
      className="font-sans min-h-screen w-full relative"
      style={{
        backgroundImage: `url(${BackgroundImage})`,
        backgroundSize: 'cover',
        backgroundPosition: 'center',
        backgroundRepeat: 'no-repeat'
      }}
    >
      {/* Top Navigation */}
      <div className="absolute top-6 right-6 z-50">
        <div className="flex items-center gap-6">
          {/* Navigation Links - Show when wallet is connected and not loading */}
          {account && !isLoading && hasHealthCard !== null && (
            <nav className="flex items-center gap-4">
              {hasHealthCard ? (
                <Link
                  to="/dashboard"
                  className="text-black hover:text-gray-600 font-medium transition-colors"
                >
                  Dashboard
                </Link>
              ) : (
                <Link
                  to="/register"
                  className="text-black hover:text-gray-600 font-medium transition-colors"
                >
                  Register Health Card
                </Link>
              )}
            </nav>
          )}

          {/* Connect Wallet Button / User Dropdown */}
          <div className="relative">
            {account ? (
              <div ref={dropdownRef}>
                <button
                  onClick={toggleDropdown}
                  className="rounded-full border-2 border-black bg-white px-4 py-2 text-sm font-medium text-black transition-colors hover:bg-black hover:text-white shadow-lg flex items-center gap-2"
                >
                  <User size={16} />
                  {account.address.slice(0, 6)}...{account.address.slice(-4)}
                </button>
                {isDropdownOpen && (
                  <div className="absolute right-0 mt-2 w-40 rounded-md bg-white border border-gray-200 shadow-lg z-[60]">
                    <button
                      onClick={handleLogout}
                      className="w-full text-left px-4 py-2 text-sm text-red-600 hover:bg-red-600 hover:text-white rounded-md flex items-center gap-2"
                    >
                      <LogOut size={16} />
                      Logout
                    </button>
                  </div>
                )}
              </div>
            ) : (
              <ConnectButton className="rounded-full border-2 border-black bg-white px-4 py-2 text-sm font-medium text-black transition-colors hover:bg-black hover:text-white shadow-lg" />
            )}
          </div>
        </div>
      </div>

      {/* Loading Overlay */}
      {isLoading && account && (
        <div className="absolute inset-0 bg-black/20 backdrop-blur-sm z-40 flex items-center justify-center">
          <div className="bg-white/95 px-8 py-6 rounded-2xl shadow-xl border flex items-center gap-4">
            <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-blue-600"></div>
            <div className="text-center">
              <p className="text-lg font-medium text-gray-800">Checking Health Card Status</p>
              <p className="text-sm text-gray-600 mt-1">Please wait...</p>
            </div>
          </div>
        </div>
      )}

      {/* Main Content */}
      <main className="flex flex-col md:flex-row items-center max-w-7xl mx-auto px-6 md:px-12 pt-40 md:pt-52">
        <section className="md:w-1/2 flex flex-col items-start">
          <h1 className="text-black font-extrabold text-[3.25rem] leading-[3.5rem] md:text-[3.5rem] md:leading-[3.75rem] tracking-tight mb-6">
            Decentralized
            <br />
            Healthcare
            <br />
            &amp; Medical Records
          </h1>
          <p className="text-gray-600 text-lg leading-7 max-w-md mb-10">
            Secure your medical data with blockchain technology. AI-powered document processing and Web3 identity verification for modern healthcare.
          </p>
          <button className="flex items-center justify-center border border-black rounded-r-full rounded-l-md px-8 py-3 text-base font-normal text-black hover:bg-gray-100 transition" type="button">
            Explore All Collections
          </button>
        </section>
      </main>
    </div>
  );
};

export default Home;