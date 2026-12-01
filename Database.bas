B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=StaticCode
Version=13.1
@EndOfDesignText@
'Database code module
'Stores the questions (words and hints) and every finished game in a SQLite
'database, so scores, the leaderboard and the player profile are kept even
'after the app is closed.

Sub Process_Globals
	Private SQL1 As SQL
End Sub

Public Sub Init
	If SQL1.IsInitialized Then Return
	SQL1.Initialize(File.DirInternal, "vocarush.db", True)
	SQL1.ExecNonQuery("CREATE TABLE IF NOT EXISTS scores (id INTEGER PRIMARY KEY AUTOINCREMENT, player TEXT, mode TEXT, score INTEGER, played_at INTEGER)")
	SQL1.ExecNonQuery("CREATE TABLE IF NOT EXISTS questions (id INTEGER PRIMARY KEY AUTOINCREMENT, mode TEXT NOT NULL, word TEXT NOT NULL, hint TEXT NOT NULL, UNIQUE (mode, word))")
	SeedQuestions
End Sub

'Adds the starting questions the first time the app runs.
'The transaction makes sure that either all of them are saved or none are.
Private Sub SeedQuestions
	Dim count As Int = SQL1.ExecQuerySingleResult("SELECT COUNT(*) FROM questions")
	If count > 0 Then Return
	SQL1.BeginTransaction
	Try
		AddQuestion("Kid", "Animal", "A living creature that is not a human or plant.")
		AddQuestion("Kid", "Banana", "A long curved fruit with a yellow skin.")
		AddQuestion("Kid", "Garden", "A plot of ground where plants such as flowers and vegetables are grown.")
		AddQuestion("Kid", "Pencil", "A tool used for writing or drawing.")
		AddQuestion("Kid", "Window", "An opening in a wall, typically covered with glass.")
		AddQuestion("Kid", "Rainbow", "A colorful arc that appears in the sky when sunlight shines on raindrops.")
		AddQuestion("Kid", "Pocket", "A small pouch sewn into clothing for carrying items.")
		AddQuestion("Kid", "Turtle", "A slow-moving reptile with a shell.")
		AddQuestion("Kid", "Pillow", "A soft cushion for supporting the head while sleeping.")
		AddQuestion("Kid", "Button", "A small, round object used to fasten clothes.")
		AddQuestion("Average", "Bizarre", "Very strange or unusual.")
		AddQuestion("Average", "Knowledge", "Information, understanding, or skill gained from experience or education.")
		AddQuestion("Average", "Grammar", "The rules of a language for speaking and writing correctly.")
		AddQuestion("Average", "Rhythm", "A strong, regular repeated pattern of sound or movement.")
		AddQuestion("Average", "Courage", "The ability to do something that frightens one; bravery.")
		AddQuestion("Average", "Priority", "Something that is more important than other things and should be dealt with first.")
		AddQuestion("Average", "Puzzle", "A game or problem that tests a person's ingenuity or knowledge.")
		AddQuestion("Average", "Journey", "An act of traveling from one place to another.")
		AddQuestion("Average", "Believe", "To accept that something is true, especially without proof.")
		AddQuestion("Average", "Whisper", "To speak very softly using one's breath rather than one's voice.")
		AddQuestion("Extreme", "Pseudonym", "A fictitious name used by an author.")
		AddQuestion("Extreme", "Onomatopoeia", "A word that imitates a sound.")
		AddQuestion("Extreme", "Obfuscate", "To make something unclear or unintelligible.")
		AddQuestion("Extreme", "Conscientious", "Wishing to do what's right; diligent.")
		AddQuestion("Extreme", "Rendezvous", "A meeting at an agreed time and place.")
		AddQuestion("Extreme", "Bureaucracy", "A system of government with many departments.")
		AddQuestion("Extreme", "Aesthetic", "Concerned with beauty or the appreciation of beauty.")
		AddQuestion("Extreme", "Rhythm", "A strong, regular repeated pattern of sound or movement.")
		AddQuestion("Extreme", "Camouflage", "The act of blending in with surroundings.")
		AddQuestion("Extreme", "Dilemma", "A situation where a tough decision must be made.")
		SQL1.TransactionSuccessful
	Catch
		Log(LastException)
	End Try
	SQL1.EndTransaction
End Sub

Private Sub AddQuestion(Mode As String, Word As String, Hint As String)
	SQL1.ExecNonQuery2("INSERT INTO questions (mode, word, hint) VALUES (?, ?, ?)", _
		Array As Object(Mode, Word, Hint))
End Sub

'Returns all the words of a mode
Public Sub GetWords(Mode As String) As List
	Init
	Dim words As List
	words.Initialize
	Dim rs As ResultSet = SQL1.ExecQuery2("SELECT word FROM questions WHERE mode = ? ORDER BY id", Array As String(Mode))
	Do While rs.NextRow
		words.Add(rs.GetString("word"))
	Loop
	rs.Close
	Return words
End Sub

'Returns the hint of a word in a mode
Public Sub GetHint(Mode As String, Word As String) As String
	Init
	Dim hint As String = "No hint available."
	Dim rs As ResultSet = SQL1.ExecQuery2("SELECT hint FROM questions WHERE mode = ? AND word = ?", Array As String(Mode, Word))
	If rs.NextRow Then hint = rs.GetString("hint")
	rs.Close
	Return hint
End Sub

'Saves one finished game
Public Sub SaveScore(Player As String, Mode As String, Score As Int)
	Init
	SQL1.ExecNonQuery2("INSERT INTO scores (player, mode, score, played_at) VALUES (?, ?, ?, ?)", _
		Array As Object(Player, Mode, Score, DateTime.Now))
End Sub

'Returns the top 10 scores of a mode as text, highest first
Public Sub GetLeaderboardText(Mode As String) As String
	Init
	Dim sb As StringBuilder
	sb.Initialize
	Dim rs As ResultSet = SQL1.ExecQuery2("SELECT player, score FROM scores WHERE mode = ? ORDER BY score DESC, played_at ASC LIMIT 10", Array As String(Mode))
	Dim rank As Int = 1
	Do While rs.NextRow
		sb.Append($"${rank}. ${rs.GetString("player")} - ${rs.GetInt("score")}"$).Append(CRLF)
		rank = rank + 1
	Loop
	rs.Close
	If sb.Length = 0 Then Return "No scores yet!"
	Return sb.ToString
End Sub

'Overall score = the player's best score in Kid + Average + Extreme
Public Sub GetOverallScore(Player As String) As Int
	Init
	Dim total As String = SQL1.ExecQuerySingleResult2( _
		"SELECT IFNULL(SUM(best), 0) FROM (SELECT MAX(score) AS best FROM scores WHERE player = ? GROUP BY mode)", _
		Array As String(Player))
	If total = Null Then Return 0
	Return total
End Sub

'Overall ranking = the player's place among all players by overall score.
'Returns 0 if the player has not finished a game yet.
Public Sub GetOverallRanking(Player As String) As Int
	Init
	Dim rs As ResultSet = SQL1.ExecQuery( _
		"SELECT player, SUM(best) AS total FROM (SELECT player, mode, MAX(score) AS best FROM scores GROUP BY player, mode) GROUP BY player ORDER BY total DESC")
	Dim rank As Int = 0
	Dim position As Int = 1
	Do While rs.NextRow
		If rs.GetString("player") = Player Then
			rank = position
			Exit
		End If
		position = position + 1
	Loop
	rs.Close
	Return rank
End Sub
