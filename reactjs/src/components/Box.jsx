import React, { useState, useEffect, useRef } from "react";
import '@components/box.scss';
import { fetchNui, useNuiEvent } from '../ui.js';

function Box() {
  const getInitialPosition = () => {
    const saved = localStorage.getItem('boxPosition');
    if (saved) {
      try {
        return JSON.parse(saved);
      } catch {
        return { x: window.innerWidth - 280, y: window.innerHeight / 1.5 - 150 };
      }
    }
    return { x: window.innerWidth - 280, y: window.innerHeight / 1.5 - 150 };
  };
  const [visible, setVisible] = useState(false);
  const [alerts, setAlerts] = useState([]);
  const [currentIndex, setCurrentIndex] = useState(0);
  const [position, setPosition] = useState(getInitialPosition);
  const dragging = useRef(false);
  const alertSoundRef = useRef(null); 
  const offset = useRef({ x: 0, y: 0 });
  const handleMouseDown = (e) => {
    dragging.current = true;
    offset.current = {
      x: e.clientX - position.x,
      y: e.clientY - position.y,
    };
  };

  const handleMouseMove = (e) => {
    if (dragging.current) {
      const newX = e.clientX - offset.current.x;
      const newY = e.clientY - offset.current.y;
      const newPosition = { x: newX, y: newY };
      setPosition(newPosition);
      localStorage.setItem('boxPosition', JSON.stringify(newPosition));
    }
  };

  const handleMouseUp = () => {
    dragging.current = false;
    fetchNui('draggingdone');
  };

  useEffect(() => {
    window.addEventListener("mousemove", handleMouseMove);
    window.addEventListener("mouseup", handleMouseUp);
    return () => {
      window.removeEventListener("mousemove", handleMouseMove);
      window.removeEventListener("mouseup", handleMouseUp);
    };
  }, []);
  // When a new alert arrives from the server (SendAlert)
  useNuiEvent('SendAlert', (data) => {
    setAlerts(prevAlerts => {
      const newAlerts = [...prevAlerts, data];
      setCurrentIndex(newAlerts.length - 1); // jump to the latest alert
      return newAlerts;
    });
    setVisible(true);
    
    
  });

  // Handle all window messages here: nextAlert, prevAlert, getCurrentAlert
  useEffect(() => {
  function handleNuiMessage(event) {
      if (!event.data || !event.data.action) return;

      switch (event.data.action) {
        case "nextAlert":
          setCurrentIndex(i => (alerts.length > 0 ? (i + 1) % alerts.length : 0));
          break;

        case "prevAlert":
          setCurrentIndex(i => (alerts.length > 0 ? (i - 1 + alerts.length) % alerts.length : 0));
          break;

        case "getCurrentAlert":
          if (alerts.length > 0) {
            const selectedAlert = alerts[currentIndex];
            fetchNui('receiveSelectedAlert', selectedAlert);
          }
          break;

        default:
          break;
      }
    }

    window.addEventListener('message', handleNuiMessage);
    return () => window.removeEventListener('message', handleNuiMessage);
  }, [alerts, currentIndex]);

  // Automatically notify server of alert change (set waypoint)
  // useEffect(() => {
  //   if (alerts.length > 0) {
  //     const selectedAlert = alerts[currentIndex];
  //     fetchNui('receiveSelectedAlert', selectedAlert);
  //   }
  // }, [currentIndex, alerts]);

  const CloseUI = () => {
    setVisible(false);
    setAlerts([]);
    setCurrentIndex(0);
    fetchNui('closeBox')
      .then(() => console.log("box is now closed :)"))
      .catch(() => console.log("t'was unable to close the box :("));
  };

  if (!visible || alerts.length === 0) return null;
  const alertData = alerts[currentIndex];
  return (
    <div className="card-container" onMouseDown={handleMouseDown}
      style={{
        position: 'fixed',
        left: `${position.x}px`,
        top: `${position.y}px`,
        cursor: 'grab',
        zIndex: 9999,
      }}>
      {alertData.showimage && (
        <div className="dispatch_image-container">
          <img className="dispatch_image" src={alertData.Image} alt="Dispatch Image" />
        </div>
      )}
            
      <main className="main-content">
        <h1><a href="#">{alertData.AlertName}</a></h1>
        <p>{alertData.Description}</p>
        <div className="respond-container">
        <div className="respond-section">
          <button className="respond_key">E</button>
          <h2>RESPOND</h2>
        </div>
        <div className="respond-section">
          <img
            src="https://i.postimg.cc/prpyV4mH/clock-selection-no-bg.png"
            alt="Clock"
            className="respond_key-image"
          />
          <p>{alertData.Time}</p>
        </div>
      </div>  
        <div className="alert-controls">
          <button>⟵</button>
          <button>⟶</button>
        </div>
      </main>

    </div>
  );
}

export default Box;
