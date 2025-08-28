import React, { useState, useEffect, useRef } from 'react';
import { useCurrentAccount, useDisconnectWallet } from '@mysten/dapp-kit';
import { Camera, User, LogOut, ArrowLeft, ScanLine, Zap } from 'lucide-react';
import { Link } from 'react-router-dom';
import BackgroundImage from '/background.webp';

const Register = () => {
  const account = useCurrentAccount();
  const { mutate: disconnect } = useDisconnectWallet();
  const [isDropdownOpen, setIsDropdownOpen] = useState(false);
  const [isScanning, setIsScanning] = useState(false);
  const [ocrData, setOcrData] = useState(null);
  const [isProcessing, setIsProcessing] = useState(false);
  const [isMinting, setIsMinting] = useState(false);
  const videoRef = useRef(null);
  const canvasRef = useRef(null);
  const dropdownRef = useRef(null);
  const streamRef = useRef(null);

  const handleLogout = () => {
    disconnect();
    setIsDropdownOpen(false);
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

  // Start camera
  const startCamera = async () => {
    try {
      const stream = await navigator.mediaDevices.getUserMedia({ 
        video: { 
          facingMode: 'environment',
          width: { ideal: 1280 },
          height: { ideal: 720 }
        } 
      });
      streamRef.current = stream;
      if (videoRef.current) {
        videoRef.current.srcObject = stream;
      }
      setIsScanning(true);
    } catch (error) {
      console.error('Camera access denied:', error);
      alert('Camera access required for document scanning');
    }
  };

  // Stop camera
  const stopCamera = () => {
    if (streamRef.current) {
      streamRef.current.getTracks().forEach(track => track.stop());
      streamRef.current = null;
    }
    setIsScanning(false);
  };

  // Capture and process image
  const captureImage = async () => {
    if (!videoRef.current || !canvasRef.current) return;

    const canvas = canvasRef.current;
    const video = videoRef.current;
    const context = canvas.getContext('2d');

    canvas.width = video.videoWidth;
    canvas.height = video.videoHeight;
    context.drawImage(video, 0, 0);

    // Convert to blob and process with OCR
    canvas.toBlob(async (blob) => {
      setIsProcessing(true);
      stopCamera();

      try {
        // Simulate AI OCR processing
        await new Promise(resolve => setTimeout(resolve, 3000));
        
        // Mock extracted data from KTP/BPJS
        const extractedData = {
          name: 'Ahmad Rizki Pratama',
          dateOfBirth: '15-08-1995',
          bloodType: 'A',
          bpjsNumber: '0001234567890',
          nik: '3201081508950001'
        };
        
        setOcrData(extractedData);
      } catch (error) {
        console.error('OCR processing failed:', error);
      } finally {
        setIsProcessing(false);
      }
    }, 'image/jpeg', 0.8);
  };

  // Mint Health Card NFT
  const mintHealthCard = async () => {
    if (!ocrData || !account) return;
    
    setIsMinting(true);
    try {
      // Here you would integrate with your Sui smart contract
      // Call mint_health_card function with the extracted data
      console.log('Minting with data:', ocrData);
      console.log('Account:', account.address);
      
      // Simulate blockchain transaction
      await new Promise(resolve => setTimeout(resolve, 5000));
      
      // Redirect to dashboard after successful minting
      window.location.href = '/dashboard';
    } catch (error) {
      console.error('Minting failed:', error);
    } finally {
      setIsMinting(false);
    }
  };

  // Cleanup on unmount
  useEffect(() => {
    return () => {
      if (streamRef.current) {
        streamRef.current.getTracks().forEach(track => track.stop());
      }
    };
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
      {/* Processing Overlay */}
      {(isProcessing || isMinting) && (
        <div className="absolute inset-0 bg-black/50 backdrop-blur-sm z-50 flex items-center justify-center">
          <div className="bg-white/95 px-8 py-6 rounded-2xl shadow-xl border text-center">
            <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-blue-600 mx-auto mb-4"></div>
            <p className="text-lg font-medium text-gray-800">
              {isProcessing ? 'AI Processing Document...' : 'Minting Health NFT Card...'}
            </p>
            <p className="text-sm text-gray-600 mt-1">
              {isProcessing ? 'Extracting information from your document' : 'Creating your blockchain identity'}
            </p>
          </div>
        </div>
      )}

      {/* Top Navigation */}
      <div className="absolute top-6 right-6 z-40">
        <div className="flex items-center gap-6">
          <nav className="flex items-center gap-4">
            <Link
              to="/"
              className="text-black hover:text-gray-600 font-medium transition-colors"
            >
              Home
            </Link>
          </nav>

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
              <div className="text-red-600 font-medium">Please connect wallet</div>
            )}
          </div>
        </div>
      </div>

      {/* Main Content */}
      <main className="flex flex-col lg:flex-row items-start justify-center max-w-7xl mx-auto px-6 md:px-12 pt-32 pb-12 gap-12">
        
        {/* Left Side - Camera Scanner */}
        <section className="lg:w-1/2 w-full">
          <div className="bg-white/90 backdrop-blur-sm rounded-2xl shadow-xl p-8">
            <h1 className="text-black font-extrabold text-3xl md:text-4xl leading-tight mb-4">
              Create Your
              <br />
              Health NFT Card
            </h1>
            <p className="text-gray-600 text-lg leading-7 mb-8">
              Scan your KTP or BPJS card with AI-powered document recognition. Your data will be securely processed and minted as an NFT.
            </p>

            {/* Camera Interface */}
            <div className="space-y-6">
              {!isScanning && !ocrData && (
                <div className="text-center">
                  <div className="border-2 border-dashed border-gray-300 rounded-xl p-12 hover:border-blue-400 transition-colors">
                    <Camera className="mx-auto h-16 w-16 text-gray-400 mb-4" />
                    <button 
                      onClick={startCamera}
                      className="inline-flex items-center gap-3 px-8 py-4 bg-blue-600 text-white rounded-xl font-semibold hover:bg-blue-700 transition text-lg"
                    >
                      <ScanLine size={24} />
                      Start Document Scanner
                    </button>
                    <p className="text-sm text-gray-500 mt-3">
                      Position your KTP or BPJS card in good lighting
                    </p>
                  </div>
                </div>
              )}

              {isScanning && (
                <div className="relative">
                  <video
                    ref={videoRef}
                    autoPlay
                    playsInline
                    className="w-full rounded-xl border-4 border-blue-400"
                  />
                  <canvas ref={canvasRef} className="hidden" />
                  
                  {/* Scanner Overlay */}
                  <div className="absolute inset-0 rounded-xl pointer-events-none">
                    <div className="absolute inset-4 border-2 border-white/80 rounded-lg">
                      <div className="absolute top-0 left-0 w-6 h-6 border-t-4 border-l-4 border-green-400 rounded-tl-lg"></div>
                      <div className="absolute top-0 right-0 w-6 h-6 border-t-4 border-r-4 border-green-400 rounded-tr-lg"></div>
                      <div className="absolute bottom-0 left-0 w-6 h-6 border-b-4 border-l-4 border-green-400 rounded-bl-lg"></div>
                      <div className="absolute bottom-0 right-0 w-6 h-6 border-b-4 border-r-4 border-green-400 rounded-br-lg"></div>
                    </div>
                    <div className="absolute bottom-4 left-1/2 transform -translate-x-1/2 bg-black/50 text-white px-4 py-2 rounded-lg text-sm">
                      Position your card within the frame
                    </div>
                  </div>

                  {/* Capture Button */}
                  <div className="flex justify-center gap-4 mt-4">
                    <button
                      onClick={captureImage}
                      className="flex items-center gap-2 px-6 py-3 bg-green-600 text-white rounded-lg font-semibold hover:bg-green-700 transition"
                    >
                      <Zap size={20} />
                      Capture & Process
                    </button>
                    <button
                      onClick={stopCamera}
                      className="px-6 py-3 bg-gray-600 text-white rounded-lg font-semibold hover:bg-gray-700 transition"
                    >
                      Cancel
                    </button>
                  </div>
                </div>
              )}

              {ocrData && (
                <div className="bg-green-50 border-2 border-green-200 rounded-xl p-6">
                  <h3 className="text-lg font-bold text-green-800 mb-4">Document Processed Successfully</h3>
                  <div className="grid grid-cols-1 md:grid-cols-2 gap-4 text-sm">
                    <div>
                      <span className="font-medium text-gray-700">Name:</span>
                      <p className="text-gray-900">{ocrData.name}</p>
                    </div>
                    <div>
                      <span className="font-medium text-gray-700">Date of Birth:</span>
                      <p className="text-gray-900">{ocrData.dateOfBirth}</p>
                    </div>
                    <div>
                      <span className="font-medium text-gray-700">Blood Type:</span>
                      <p className="text-gray-900">{ocrData.bloodType}</p>
                    </div>
                    <div>
                      <span className="font-medium text-gray-700">BPJS Number:</span>
                      <p className="text-gray-900">{ocrData.bpjsNumber}</p>
                    </div>
                  </div>
                  <div className="flex gap-3 mt-6">
                    <button
                      onClick={mintHealthCard}
                      disabled={!account}
                      className="flex-1 bg-blue-600 text-white px-6 py-3 rounded-lg font-semibold hover:bg-blue-700 transition disabled:bg-gray-400 disabled:cursor-not-allowed"
                    >
                      Mint Health NFT Card
                    </button>
                    <button
                      onClick={() => setOcrData(null)}
                      className="px-6 py-3 bg-gray-200 text-gray-700 rounded-lg hover:bg-gray-300 transition"
                    >
                      Retry
                    </button>
                  </div>
                </div>
              )}
            </div>
          </div>
        </section>

        {/* Right Side - NFT Card Preview */}
        <section className="lg:w-1/2 w-full">
          <div className="sticky top-32">
            <div className="bg-white/90 backdrop-blur-sm rounded-2xl shadow-xl p-8">
              <h2 className="text-2xl font-bold text-gray-900 mb-6">Your Health NFT Card</h2>
              
              {/* NFT Card Design */}
              <div className="relative">
                <div className="aspect-[1.6/1] bg-gradient-to-br from-blue-600 via-purple-600 to-blue-800 rounded-2xl p-8 text-white shadow-2xl">
                  <div className="flex justify-between items-start mb-6">
                    <div>
                      <h3 className="text-sm font-medium opacity-90">HEALTH IDENTITY</h3>
                      <div className="w-12 h-2 bg-white/40 rounded-full mt-1"></div>
                    </div>
                    <div className="text-right text-xs opacity-75">
                      <div>BLOCKCHAIN VERIFIED</div>
                      <div className="mt-1">SUI NETWORK</div>
                    </div>
                  </div>

                  <div className="space-y-4">
                    <div>
                      <div className="text-xs opacity-75 mb-1">PATIENT NAME</div>
                      <div className="text-xl font-bold">
                        {ocrData?.name || '████████████████'}
                      </div>
                    </div>
                    
                    <div className="grid grid-cols-2 gap-4">
                      <div>
                        <div className="text-xs opacity-75 mb-1">DATE OF BIRTH</div>
                        <div className="font-semibold">
                          {ocrData?.dateOfBirth || '██/██/████'}
                        </div>
                      </div>
                      <div>
                        <div className="text-xs opacity-75 mb-1">BLOOD TYPE</div>
                        <div className="font-semibold text-lg">
                          {ocrData?.bloodType || '██'}
                        </div>
                      </div>
                    </div>

                    <div>
                      <div className="text-xs opacity-75 mb-1">BPJS NUMBER</div>
                      <div className="font-mono text-sm">
                        {ocrData?.bpjsNumber || '████████████'}
                      </div>
                    </div>
                  </div>

                  <div className="absolute bottom-6 right-6">
                    <div className="w-16 h-16 bg-white/20 rounded-lg flex items-center justify-center">
                      <div className="text-xs text-center">
                        QR<br/>CODE
                      </div>
                    </div>
                  </div>
                </div>

                {!ocrData && (
                  <div className="absolute inset-0 bg-black/20 rounded-2xl flex items-center justify-center backdrop-blur-sm">
                    <div className="text-center text-white">
                      <ScanLine size={48} className="mx-auto mb-3 opacity-60" />
                      <p className="font-medium">Scan your document to preview</p>
                    </div>
                  </div>
                )}
              </div>

              <div className="mt-6 space-y-3">
                <div className="flex items-center justify-between text-sm">
                  <span className="text-gray-600">Network:</span>
                  <span className="font-medium">Sui Blockchain</span>
                </div>
                <div className="flex items-center justify-between text-sm">
                  <span className="text-gray-600">Type:</span>
                  <span className="font-medium">Health Identity NFT</span>
                </div>
                <div className="flex items-center justify-between text-sm">
                  <span className="text-gray-600">Status:</span>
                  <span className={`font-medium ${ocrData ? 'text-green-600' : 'text-orange-600'}`}>
                    {ocrData ? 'Ready to Mint' : 'Pending Scan'}
                  </span>
                </div>
              </div>
            </div>
          </div>
        </section>
      </main>
    </div>
  );
};

export default Register;