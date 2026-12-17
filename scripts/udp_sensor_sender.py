#!/usr/bin/env python3
"""
UDP Sensor Data Sender - Test Script
Sends simulated gyroscope, accelerometer, and magnetometer data via UDP
"""

import socket
import json
import time
import math
import random
import binascii
import argparse

# Configuration
UDP_IP = "127.0.0.1"  # localhost
UDP_PORT = 12345

def generate_sensor_data(timestamp):
    """Generate simulated sensor data"""
    # Simulate gyroscope (rotation rates in radians/second - NOT degrees!)
    # Madgwick filter expects radians/sec, just like Android sensors
    gyroscope = {
        "x": math.sin(timestamp * 0.025) * 0.87,   # ~50 deg/s = 0.87 rad/s
        "y": math.cos(timestamp * 0.015) * 0.52,   # ~30 deg/s = 0.52 rad/s
        "z": math.sin(timestamp * 0.035) * 0.35    # ~20 deg/s = 0.35 rad/s
    }
    
    # Simulate accelerometer (m/s²)
    accelerometer = {
        "x": math.sin(timestamp * 0.06) * 2.0,
        "y": math.cos(timestamp * 0.04) * 1.5,
        "z": 9.81 + math.sin(timestamp * 0.02) * 0.5  # Gravity with small variation
    }
    
    # Simulate magnetometer (µT - microtesla)
    magnetometer = {
        "x": 25.0 + math.sin(timestamp * 0.01) * 5.0,
        "y": -15.0 + math.cos(timestamp * 0.0075) * 3.0,
        "z": -40.0 + math.sin(timestamp * 0.0125) * 4.0
    }
    
    return {
        "timestamp": timestamp,
        "gyroscope": gyroscope,
        "accelerometer": accelerometer,
        "magnetometer": magnetometer
    }

def main():
    # Parse command-line arguments
    parser = argparse.ArgumentParser(description="UDP sensor data sender with optional packet loss/corruption simulation")
    parser.add_argument("--packet-loss", type=float, default=0.0, metavar="RATE",
                        help="Packet loss probability (0.0-1.0, default: 0.0)")
    parser.add_argument("--corrupt-checksum", type=float, default=0.0, metavar="RATE",
                        help="Checksum corruption probability (0.0-1.0, default: 0.0)")
    parser.add_argument("--corrupt-data", type=float, default=0.0, metavar="RATE",
                        help="Data corruption probability (0.0-1.0, default: 0.0)")
    parser.add_argument("--verbose", action="store_true",
                        help="Print detailed packet status (loss/corruption events)")
    args = parser.parse_args()

    # Validate ranges
    args.packet_loss = max(0.0, min(1.0, args.packet_loss))
    args.corrupt_checksum = max(0.0, min(1.0, args.corrupt_checksum))
    args.corrupt_data = max(0.0, min(1.0, args.corrupt_data))

    # Create UDP socket
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    
    print(f"Sending sensor data to {UDP_IP}:{UDP_PORT}")
    
    # Print configuration
    if args.packet_loss > 0 or args.corrupt_checksum > 0 or args.corrupt_data > 0:
        print("=" * 60)
        print("Network Simulation Configuration:")
        if args.packet_loss > 0:
            print(f"  Packet Loss:         {args.packet_loss * 100:.1f}%")
        if args.corrupt_checksum > 0:
            print(f"  Checksum Corruption: {args.corrupt_checksum * 100:.1f}%")
        if args.corrupt_data > 0:
            print(f"  Data Corruption:     {args.corrupt_data * 100:.1f}%")
        print("=" * 60)
    else:
        print("Network simulation disabled (all flags at 0%)")
    
    print("Press Ctrl+C to stop\n")
    
    send_timestamp = 0.0
    mock_timestamp = 0.0
    sequence_id = 0
    start_time_us = int(time.time() * 1e6)  # Microseconds since epoch
    
    # State management
    is_moving = True
    state_timer = 0.0
    MOVING_DURATION = 10.0
    STATIONARY_DURATION = 5.0
    
    try:
        while True:
            # Update state
            state_timer += 0.1
            if is_moving and state_timer >= MOVING_DURATION:
                is_moving = False
                state_timer = 0.0
                print("\n--- SWITCHING TO STATIONARY STATE ---\n")
            elif not is_moving and state_timer >= STATIONARY_DURATION:
                is_moving = True
                state_timer = 0.0
                print("\n--- SWITCHING TO MOVING STATE ---\n")

            # Update mock timestamp only if moving
            if is_moving:
                mock_timestamp += 0.1
            
            # Generate base sensor data using mock_timestamp
            base_data = generate_sensor_data(mock_timestamp)
            
            # Add noise
            # Gyro noise: ~0.005 rad/s
            gyro_noise = {k: random.uniform(-0.005, 0.005) for k in ['x', 'y', 'z']}
            # Accel noise: ~0.05 m/s²
            accel_noise = {k: random.uniform(-0.05, 0.05) for k in ['x', 'y', 'z']}
            # Mag noise: ~0.2 µT
            mag_noise = {k: random.uniform(-0.2, 0.2) for k in ['x', 'y', 'z']}
            
            # Construct sensor data (without metadata)
            # Format as strings with fixed precision (matching the bridge and receiver)
            gx = f"{(base_data['gyroscope']['x'] if is_moving else 0.0) + gyro_noise['x']:.10f}"
            gy = f"{(base_data['gyroscope']['y'] if is_moving else 0.0) + gyro_noise['y']:.10f}"
            gz = f"{(base_data['gyroscope']['z'] if is_moving else 0.0) + gyro_noise['z']:.10f}"
            
            ax = f"{base_data['accelerometer']['x'] + accel_noise['x']:.10f}"
            ay = f"{base_data['accelerometer']['y'] + accel_noise['y']:.10f}"
            az = f"{base_data['accelerometer']['z'] + accel_noise['z']:.10f}"
            
            mx = f"{base_data['magnetometer']['x'] + mag_noise['x']:.10f}"
            my = f"{base_data['magnetometer']['y'] + mag_noise['y']:.10f}"
            mz = f"{base_data['magnetometer']['z'] + mag_noise['z']:.10f}"

            sensor_data = {
                "gyroscope": {"x": gx, "y": gy, "z": gz},
                "accelerometer": {"x": ax, "y": ay, "z": az},
                "magnetometer": {"x": mx, "y": my, "z": mz}
            }
            
            # Calculate checksum from the string values
            checksum_str = f"{gx},{gy},{gz},{ax},{ay},{az},{mx},{my},{mz}"
            checksum = binascii.crc32(checksum_str.encode()) & 0xFFFFFFFF
            
            # Calculate timestamp in microseconds since start
            current_time_us = int(time.time() * 1e6)
            timestamp_us = current_time_us - start_time_us
            
            # Construct final packet with protocol metadata
            final_data = {
                "sequence_id": sequence_id,
                "timestamp_us": timestamp_us,
                "checksum": checksum,
                **sensor_data
            }
            
            # Convert to JSON
            json_data = json.dumps(final_data)
            
            # === NETWORK SIMULATION ===
            
            packet_dropped = False
            checksum_corrupted = False
            data_corrupted = False
            
            # Simulate packet loss
            if random.random() < args.packet_loss:
                packet_dropped = True
                if args.verbose:
                    print(f"[LOSS] Seq: {sequence_id} - Packet dropped")
            
            # Simulate checksum corruption
            elif random.random() < args.corrupt_checksum:
                checksum_corrupted = True
                final_data["checksum"] = (final_data["checksum"] + random.randint(1, 0xFFFFFFFF)) & 0xFFFFFFFF
                json_data = json.dumps(final_data)
                if args.verbose:
                    print(f"[CORRUPT_CRC] Seq: {sequence_id} - Checksum corrupted to {final_data['checksum']}")
            
            # Simulate data corruption (corrupt one sensor value)
            elif random.random() < args.corrupt_data:
                data_corrupted = True
                # Randomly choose which sensor to corrupt
                sensor_type = random.choice(["gyroscope", "accelerometer", "magnetometer"])
                axis = random.choice(["x", "y", "z"])
                
                # Corrupt the value with a large random offset
                original_val = float(final_data[sensor_type][axis])
                corrupted_val = original_val + random.uniform(-500, 500)
                final_data[sensor_type][axis] = f"{corrupted_val:.10f}"
                
                # Recalculate checksum for the corrupted data
                gx_c = final_data["gyroscope"]["x"]
                gy_c = final_data["gyroscope"]["y"]
                gz_c = final_data["gyroscope"]["z"]
                ax_c = final_data["accelerometer"]["x"]
                ay_c = final_data["accelerometer"]["y"]
                az_c = final_data["accelerometer"]["z"]
                mx_c = final_data["magnetometer"]["x"]
                my_c = final_data["magnetometer"]["y"]
                mz_c = final_data["magnetometer"]["z"]
                
                checksum_str_c = f"{gx_c},{gy_c},{gz_c},{ax_c},{ay_c},{az_c},{mx_c},{my_c},{mz_c}"
                final_data["checksum"] = binascii.crc32(checksum_str_c.encode()) & 0xFFFFFFFF
                json_data = json.dumps(final_data)
                if args.verbose:
                    print(f"[CORRUPT_DATA] Seq: {sequence_id} - {sensor_type}.{axis} corrupted to {corrupted_val:.2f}")
            
            # Send packet if not dropped
            if not packet_dropped:
                sock.sendto(json_data.encode(), (UDP_IP, UDP_PORT))
                
                # Print what was sent
                state_str = "MOVING" if is_moving else "STATIONARY"
                status = "OK"
                if checksum_corrupted:
                    status = "CRC_CORRUPT"
                elif data_corrupted:
                    status = "DATA_CORRUPT"
                
                print(f"Sent at t={send_timestamp:.2f}s ({state_str}) - Seq: {sequence_id}, Status: {status}")
                if not args.verbose or (not checksum_corrupted and not data_corrupted):
                    print(f"  Timestamp: {timestamp_us} µs, Checksum: {final_data['checksum']}")
                    print(f"  Gyro: ({final_data['gyroscope']['x']}, {final_data['gyroscope']['y']}, {final_data['gyroscope']['z']}) rad/s")
                    print(f"  Accel: ({final_data['accelerometer']['x']}, {final_data['accelerometer']['y']}, {final_data['accelerometer']['z']}) m/s²")
                    print(f"  Mag: ({final_data['magnetometer']['x']}, {final_data['magnetometer']['y']}, {final_data['magnetometer']['z']}) µT")
                print()
            
            # Wait and increment counters
            time.sleep(0.1)  # Send at 10 Hz
            send_timestamp += 0.1
            sequence_id += 1
            
    except KeyboardInterrupt:
        print("\nStopped sending data")
    finally:
        sock.close()

if __name__ == "__main__":
    main()
