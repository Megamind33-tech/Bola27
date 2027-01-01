# The text that goes with every film: python upload.py > UPLOAD.md
from scripts import E
import re
def ask(e):
    q=[x for x in re.split('(?<=[.?!]) ',e['lines'][-1][0]) if x.endswith('?')]
    return (q[0] if q else {3:'Which of our players looks the most real to you?',6:'Which phone do you have, and would you help us test?',7:'What should we fix first?'}[e['n']])+' Write it in the comments.'
print('# Uploading the devlog films\n\nOne film a day, seven days. For every film: the video, its picture (`-thumbnail.jpg`), its subtitles (`.srt`, under "Subtitles" in YouTube Studio), and the text below.\n\nThe voice is made by a computer (Kokoro, free to use, also for videos that earn money). The music is our own. Every picture is from our own game.\n')
for e in E:
    print(f"## Day {e['n']}\n\n**Title**\n\n{e['title']} | Bola27 Devlog {e['n']}\n\n**Description**\n\n{e['about']}\n\nBola27 is a street football and futsal game for phones, made from nothing and shown as it grows. Seven films, one a day: this is film {e['n']} of 7.\n\n{ask(e)}\n\nVoice: Kokoro (computer voice). Players, clubs and sponsors in the game are invented.\n\n#football #gamedev #devlog #streetfootball #mobilegame\n\n**Tags**\n\n{e['tags']}\n")
