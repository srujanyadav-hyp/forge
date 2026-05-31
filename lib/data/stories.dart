import 'package:flutter/foundation.dart';

/// Read-only short stories and historical anecdotes bundled with the app.
/// Each piece is short enough to be finished in a single sitting (3-8 min).
/// Nothing here links out — closure is the point.
@immutable
class Story {
  const Story({
    required this.id,
    required this.title,
    required this.author,
    required this.category,
    required this.minutes,
    required this.body,
  });

  final String id;
  final String title;
  final String author;
  final String category; // "Short story" | "History" | "Stoic"
  final int minutes;
  final String body;
}

const List<Story> kStories = [
  Story(
    id: 's1',
    title: 'The Cup of Tea',
    author: 'Zen tradition',
    category: 'Short story',
    minutes: 2,
    body: '''A university professor went to visit a famous Zen master. While the master quietly served tea, the professor talked about Zen. The master poured the visitor's cup to the brim, and then kept pouring.

The professor watched the overflowing cup until he could no longer restrain himself.

"It's overfull! No more will go in!" the professor blurted.

"You are like this cup," the master replied. "How can I show you Zen unless you first empty your cup?"

The lesson is older than the story. To learn anything new, you have to make room for it. To become someone new, you have to be willing to set down some of who you have been.

Empty the cup. Then drink.''',
  ),
  Story(
    id: 's2',
    title: 'The Two Wolves',
    author: 'Cherokee teaching',
    category: 'Short story',
    minutes: 2,
    body: '''An old Cherokee was teaching his grandson about life. "A fight is going on inside me," he said to the boy.

"It is a terrible fight, and it is between two wolves. One is evil — he is anger, envy, sorrow, regret, greed, arrogance, self-pity, guilt, resentment, inferiority, lies, false pride, superiority, and ego.

The other is good — he is joy, peace, love, hope, serenity, humility, kindness, benevolence, empathy, generosity, truth, compassion, and faith.

The same fight is going on inside you — and inside every other person, too."

The grandson thought about it for a minute and then asked his grandfather, "Which wolf will win?"

The old Cherokee simply replied: "The one you feed."

There is no decision tree here. No clever framework. Just a quiet question, asked every day, at every fork: which one am I feeding today?''',
  ),
  Story(
    id: 's3',
    title: 'Marcus Aurelius, Alone with a Notebook',
    author: 'History',
    category: 'History',
    minutes: 4,
    body: '''In the second century AD, the man who ruled the largest empire on earth lay awake at night and wrote to himself.

He commanded armies. He held the lives of millions in his hand. He was, by any external measure, the most powerful person alive. And yet what he wrote — in private, never intending it to be seen — was not strategy or boasting. It was reminders to himself to be a better man tomorrow than he was today.

He wrote things like: "When you arise in the morning, think of what a precious privilege it is to be alive — to breathe, to think, to enjoy, to love."

He wrote: "You have power over your mind — not outside events. Realize this, and you will find strength."

He wrote: "Waste no more time arguing what a good man should be. Be one."

These notes were rediscovered centuries later and published as Meditations. Two thousand years later, people on every continent still read them. Not because the writing is beautiful (it is plain and direct), but because it is honest. Here is the most powerful man in the world admitting, every night, that he is struggling — with anger, with laziness, with vanity, with the urge to do the easy thing instead of the right thing — and quietly recommitting himself the next day.

The lesson is not that you need to be an emperor to live well. The lesson is the opposite. If even the emperor of Rome had to remind himself, every single morning, of who he wanted to be — then so do you. So does everyone.

The work is never finished. That is not a bug. That is the whole thing.''',
  ),
  Story(
    id: 's4',
    title: 'The Boy and the Mountain',
    author: 'Original',
    category: 'Short story',
    minutes: 3,
    body: '''There was once a boy who lived in a village at the foot of a mountain. From his window, he could see the peak every morning, sharp against the sky.

When he was seven, he told his mother he would climb it one day.

She nodded and said, "Then start walking."

He did not. He waited for the right boots. He waited for the right weather. He waited for a friend who wanted to go with him. He waited until he was older, and stronger, and ready.

When he was twelve, he told his father he would climb it that summer.

His father nodded and said, "Then start walking."

He did not. He told himself the mountain would still be there. He told himself there was time. He told himself he was preparing.

When he was twenty, he met a girl who asked what he wanted from his life. He said he wanted to climb the mountain. She asked when. He said, soon.

She left.

When he was forty, he could still see the mountain from his window. It looked exactly the same as it had when he was seven. He did not.

One night he could not sleep. He got out of bed in the dark, put on whatever shoes were by the door, and walked out of the village. He walked all night. By dawn he had reached the lower slopes.

He kept walking.

It took him eleven days to reach the top. He cried when he got there. Not because the view was beautiful — it was — but because he understood, finally, what his mother had said when he was seven.

You don't climb the mountain by being ready. You climb it by walking.

Anything you have been putting off — start walking. Tonight, if you can. Today is fine too. The mountain has been waiting your whole life. It will not wait forever.''',
  ),
  Story(
    id: 's5',
    title: 'The Founding of Carthage',
    author: 'History',
    category: 'History',
    minutes: 4,
    body: '''According to legend, the city of Carthage was founded by a woman named Dido, a princess who had fled her brother in Tyre after he murdered her husband for his wealth. She arrived on the coast of what is now Tunisia with nothing — a small group of loyalists, a few ships, and her grief.

She went to the local king and asked to buy land. He, suspicious of strangers, offered her only as much land as could be covered by the hide of a single ox.

She agreed.

Then she did something nobody expected. She had the hide cut into thin strips — so thin they could be tied end to end into a single, very long cord. With that cord, she encircled an entire hill.

The king honored the deal. He had agreed to it. There it was, in writing.

On that hill, Dido built Carthage. Within two hundred years, the city she founded with a clever interpretation of a single ox-hide became one of the most powerful trading empires in the Mediterranean — a rival even of Rome.

The lesson is not that you should be clever for the sake of cleverness. The lesson is that constraints are negotiable in ways most people never imagine. When you are told what you can have, ask precisely how it is measured. When you are told something is impossible, ask precisely what it would require to make it possible. The rules of the world bend more than people think — and the people who bend them are not always the strongest or the richest. They are the ones who looked at the rules carefully enough to see where they could be honored, exactly as written, and turned.''',
  ),
  Story(
    id: 's6',
    title: 'On Doing the Hard Thing First',
    author: 'Original — Stoic',
    category: 'Stoic',
    minutes: 2,
    body: '''There is a small mercy in this: the hardest thing on your list each day, the one you keep pushing to later, is rarely the longest thing. The thing you have been avoiding for a week — the conversation, the workout, the page of writing, the email, the apology — usually takes 20 minutes once you begin.

The avoidance takes hours. The avoidance takes the whole day, every day, until you do it.

So here is the trade you are actually making: 20 minutes of discomfort, once, for 8 hours of low-grade guilt and tiredness, every day, indefinitely.

Phrased that way, it is not even a difficult math problem.

Start with the hard thing. Not because it is virtuous, not because Seneca said so, not because some app is asking you to. Start with it because every other thing you do that day will be lighter once it is done. The rest of the day will feel like a gift, instead of a tax.

It will not feel that way before you do it. It rarely does. That is the trick the avoidance is playing on you.

Do it anyway. Then drink your coffee in peace.''',
  ),
];
