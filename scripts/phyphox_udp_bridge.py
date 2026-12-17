import requests, socket, json, time, math, binascii, argparse, random

PHONE_IP = "192.168.1.240"
# PHONE_IP = "172.28.231.91"
PHONE_PORT = 8080
UDP_TARGET = ("127.0.0.1", 12345)
sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
sequence_id = 0
start_time_us = int(time.time() * 1e6)

# Parse command-line arguments
parser = argparse.ArgumentParser(description="phyphox UDP bridge with optional packet loss/corruption simulation")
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

def get_val(d, *keys):
    """Safely extract nested value or return 0"""
    try:
        v = d
        for k in keys:
            v = v[k]
        return v[0] if isinstance(v, list) else v
    except Exception:
        return 0.0

while True:
    try:
        resp = requests.get(f"http://{PHONE_IP}:{PHONE_PORT}/get?accX&accY&accZ&magX&magY&magZ&gyrX&gyrY&gyrZ").json()
        buf = resp.get("buffer", {})

        # Construct sensor data as strings with fixed precision
        gx = f"{get_val(buf, 'gyrX', 'buffer'):.10f}"
        gy = f"{get_val(buf, 'gyrY', 'buffer'):.10f}"
        gz = f"{get_val(buf, 'gyrZ', 'buffer'):.10f}"
        ax = f"{get_val(buf, 'accX', 'buffer'):.10f}"
        ay = f"{get_val(buf, 'accY', 'buffer'):.10f}"
        az = f"{get_val(buf, 'accZ', 'buffer'):.10f}"
        mx = f"{get_val(buf, 'magX', 'buffer'):.10f}"
        my = f"{get_val(buf, 'magY', 'buffer'):.10f}"
        mz = f"{get_val(buf, 'magZ', 'buffer'):.10f}"
        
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
        data = {
            "sequence_id": sequence_id,
            "timestamp_us": timestamp_us,
            "checksum": checksum,
            **sensor_data
        }

        msg = json.dumps(data).encode()
        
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
            data["checksum"] = (data["checksum"] + random.randint(1, 0xFFFFFFFF)) & 0xFFFFFFFF
            msg = json.dumps(data).encode()
            if args.verbose:
                print(f"[CORRUPT_CRC] Seq: {sequence_id} - Checksum corrupted to {data['checksum']}")
        
        # Simulate data corruption (corrupt one sensor value)
        elif random.random() < args.corrupt_data:
            data_corrupted = True
            # Randomly choose which sensor to corrupt
            sensor_type = random.choice(["gyroscope", "accelerometer", "magnetometer"])
            axis = random.choice(["x", "y", "z"])
            
            # Corrupt the value with a large random offset
            original_val = float(data[sensor_type][axis])
            corrupted_val = original_val + random.uniform(-500, 500)
            data[sensor_type][axis] = f"{corrupted_val:.10f}"
            
            # Recalculate checksum for the corrupted data
            gx_c = data["gyroscope"]["x"]
            gy_c = data["gyroscope"]["y"]
            gz_c = data["gyroscope"]["z"]
            ax_c = data["accelerometer"]["x"]
            ay_c = data["accelerometer"]["y"]
            az_c = data["accelerometer"]["z"]
            mx_c = data["magnetometer"]["x"]
            my_c = data["magnetometer"]["y"]
            mz_c = data["magnetometer"]["z"]
            
            checksum_str_c = f"{gx_c},{gy_c},{gz_c},{ax_c},{ay_c},{az_c},{mx_c},{my_c},{mz_c}"
            data["checksum"] = binascii.crc32(checksum_str_c.encode()) & 0xFFFFFFFF
            msg = json.dumps(data).encode()
            if args.verbose:
                print(f"[CORRUPT_DATA] Seq: {sequence_id} - {sensor_type}.{axis} corrupted to {corrupted_val:.2f}")
        
        # Send packet if not dropped
        if not packet_dropped:
            sock.sendto(msg, UDP_TARGET)
            status = "OK"
            if checksum_corrupted:
                status = "CRC_CORRUPT"
            elif data_corrupted:
                status = "DATA_CORRUPT"
            print(f"Seq: {sequence_id}, Checksum: {data['checksum']}, Status: {status}")
        
        sequence_id += 1

        time.sleep(0.1)  # 10Hz update rate
    except Exception as e:
        print("Error:", e)
        time.sleep(1)
