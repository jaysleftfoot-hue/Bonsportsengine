#!/bin/sh
# views.sh name seconds args: films the same throw from several sides at once, his hand up close and his whole body.
cd "$(dirname "$0")"; n=$1; s=$2; shift 2
for v in front target rear body; do
	a="hand=$v"; [ $v = body ] && a="zoom"
	SHEET=1 sh film.sh ${n}_$v $s "$@" follow=QB $a > out/${n}_$v.txt 2>&1 &
done; wait
grep -h "SCRIPT ERROR\|Parse" -A1 out/${n}_*.txt | sort | uniq -c | head
