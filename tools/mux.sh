cd "$(dirname "$0")/../build/demo"; mkdir -p ../../app/demo
ffmpeg -v error -y -i $1 -i a.wav -i en.srt -i hi.srt -i c.txt -map 0:v -map 1:a -map 2 -map 3 -map_metadata 4 -map_chapters 4 -c:v copy -c:a aac -b:a 192k -c:s srt -metadata:s:s:0 language=eng -metadata:s:s:1 language=hin -disposition:s:0 default "$2"
