-- MySQL dump 10.13  Distrib 8.0.46, for Win64 (x86_64)
--
-- Host: localhost    Database: snm
-- ------------------------------------------------------
-- Server version	8.0.46

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

--
-- Table structure for table `filesdata`
--

DROP TABLE IF EXISTS `filesdata`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `filesdata` (
  `fileid` int unsigned NOT NULL AUTO_INCREMENT,
  `filename` varchar(30) DEFAULT NULL,
  `filedata` longblob,
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  `userid` int unsigned DEFAULT NULL,
  PRIMARY KEY (`fileid`),
  KEY `userid` (`userid`),
  CONSTRAINT `filesdata_ibfk_1` FOREIGN KEY (`userid`) REFERENCES `userdata` (`userid`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `filesdata`
--

LOCK TABLES `filesdata` WRITE;
/*!40000 ALTER TABLE `filesdata` DISABLE KEYS */;
INSERT INTO `filesdata` VALUES (1,'app.py',_binary 'from flask import Flask,request,redirect,url_for,render_template,flash,session\r\nimport flask_excel as excel\r\nfrom flask_session import Session #it is the security layer for created session\r\n#session in flask is a dictionary like object\r\nfrom otp import generateotp #function names\r\nfrom cmail import send_mail\r\nfrom stoken import endata,dndata #function names\r\n\r\n\r\n#mysql connection\r\nfrom mysql.connector import (connection)\r\nmydb=connection.MySQLConnection(user=\'root\', host=\'localhost\',password=\'srikanth\',database=\'snm\')\r\n\r\napp=Flask(__name__)\r\nexcel.init_excel(app) #initizations of flask app \r\napp.secret_key=\"code8585\"\r\n\r\napp.config[\'SESSION_TYPE\']=\'filesystem\'\r\n#session app integration\r\nSession(app)\r\n\r\n\r\n\r\n#welcome page\r\n@app.route(\'/\',methods=[\'GET\'])\r\ndef Home():\r\n    return render_template(\'welcome.html\')\r\n\r\n#register page\r\n@app.route(\'/register\',methods=[\'GET\',\'POST\'])\r\ndef register():\r\n    if request.method==\'POST\':\r\n        username=request.form[\'username\']\r\n        useremail=request.form[\'useremail\']\r\n        userpassword=request.form[\'userpassword\']\r\n        genotp=generateotp() #calling the function\r\n        userdetails={\'username\':username,\'useremail\':useremail,\'userpassword\':userpassword,\'userotp\':genotp}\r\n        subject=\'User validation OTP for SNM\'\r\n        body=f\'Use the Given OTP {genotp}\'\r\n        send_mail(to=useremail,subject=subject,body=body)\r\n        # flash(\"OTP has been sent to the mail\")\r\n        return redirect(url_for(\'otpverify\',serverdata=endata(data=userdetails)))\r\n    return render_template(\'registerform.html\')\r\n\r\n\r\n#otp page\r\n@app.route(\'/otpverify/<serverdata>\',methods=[\'GET\',\'POST\'])\r\ndef otpverify(serverdata):\r\n    if request.method==\'POST\':\r\n        try:\r\n            user_details=dndata(data=serverdata) #{\'username\':username,\'useremail\':useremail,\'userpassword\':userpassword,\'userotp\':genotp}\r\n        except Exception as e:\r\n            print(\"Error in deserilazing data\",str(e))\r\n            return redirect(url_for(\'register\'))\r\n        userotp=request.form[\'otp\']\r\n        if user_details[\'userotp\']==userotp:\r\n            try:\r\n                #DB connection\r\n                cursor=mydb.cursor(buffered=True) #cursor is used to interact with mysql server\r\n                cursor.execute(\'insert into userdata(username,useremail,userpassword) values(%s,%s,%s)\',[user_details[\'username\'],user_details\r\n                [\'useremail\'],user_details[\'userpassword\']])\r\n                mydb.commit() #to save the insert commands permenantly\r\n                cursor.close()\r\n            except Exception as e:\r\n                print(\'MYSQL ERROR\',str(e))\r\n                flash(\'cannot store the details\')\r\n                return redirect(url_for(\'otpverify\',serverdata=serverdata))\r\n            else:\r\n                flash(\'User registered successfully\')\r\n                return \'login\'\r\n\r\n        else:\r\n            flash(\'OTP was wrong Please enter again\')\r\n    return render_template(\'otp.html\')\r\n\r\n\r\n#login page\r\n@app.route(\'/login\',methods=[\'GET\',\'POST\'])\r\ndef login():\r\n    if request.method==\'POST\':\r\n        login_useremail=request.form[\'useremail\']\r\n        login_userpassword=request.form[\'userpassword\']\r\n        try:\r\n            cursor=mydb.cursor(buffered=True)\r\n            cursor.execute(\'select count(*) from userdata where useremail=%s\',[login_useremail])\r\n            email_count=cursor.fetchone() #(1,) or (0,)\r\n            \r\n        except Exception as e:\r\n            print(\'MYSQL ERROR\',str(e))\r\n            flash(\'could not verified your email \')\r\n            return redirect(url_for(\'login\'))\r\n        else:\r\n            if email_count[0] > 0:\r\n                cursor.execute(\'select userpassword from userdata where useremail=%s\',[login_useremail])\r\n                stored_password=cursor.fetchone() #(12345,)\r\n                cursor.close()\r\n                if stored_password[0]==login_userpassword:\r\n                    print(session,\'before session\')\r\n                    #creating a session\r\n                    session[\'user\']=login_useremail #sessions are key value pairs \r\n                    print(session,\'after session\')\r\n\r\n                    return redirect(url_for(\'dashboard\'))\r\n                else:\r\n                    flash(\'password was wrong\')\r\n                    return redirect(url_for(\'login\'))\r\n            elif email_count[0]<=0:\r\n                flash(\'no email is found pls check\')\r\n                return redirect(url_for(\'login\'))\r\n        \r\n    return render_template(\'login.html\')\r\n\r\n#dashboard page\r\n@app.route(\'/dashboard\',methods=[\'GET\'])\r\ndef dashboard():\r\n    return render_template(\'dashboard.html\')\r\n\r\n\r\n#addnotes pages\r\n@app.route(\'/addnotes\',methods=[\'GET\',\'POST\'])\r\ndef addnotes():\r\n    if not session.get(\'user\'):\r\n        flash(\"please login first\")\r\n        return redirect(url_for(\'login\'))\r\n    if request.method==\'POST\':\r\n       notes_title=request.form[\'title\']\r\n       notes_desc=request.form[\'description\']\r\n       try:\r\n        useremail=session.get(\'user\')\r\n        cursor=mydb.cursor(buffered=True)\r\n        #buffered=True it tells mysql connector to fetch the complete query result and store it in memory immediately,instead of fetching rows gradually.\r\n        cursor.execute(\'select userid from userdata where useremail=%s\',[useremail])\r\n        user_id=cursor.fetchone()[0] #(1, ) (0, )\r\n        cursor.execute(\'insert into notesdata(title,description,userid) values(%s,%s,%s)\',[notes_title,notes_desc,user_id])\r\n        #%s is a parameter placeholder to dynamically pass user input into sql queries.str,int,float-->%s\r\n        mydb.commit()\r\n        cursor.close()\r\n       except Exception as e:\r\n        print(\'MYSQL ERROR\',str(e))\r\n        flash(\'could not save the notes\')\r\n        return redirect(url_for(\'addnotes\'))\r\n       else:\r\n        flash(\'Notes details successfully stored\')\r\n        return redirect(url_for(\'addnotes\'))\r\n    return render_template(\'addnotes.html\')\r\n\r\n\r\n#viewallnotes page\r\n@app.route(\'/viewallnotes\',methods=[\'GET\'])\r\ndef viewallnotes():\r\n    if not session.get(\'user\'):\r\n        flash(\"please login first\")\r\n        return redirect(url_for(\'login\'))\r\n    try:\r\n        useremail=session.get(\'user\')\r\n        cursor=mydb.cursor(buffered=True)\r\n        cursor.execute(\'select userid from userdata where useremail=%s\',[useremail])\r\n        user_id=cursor.fetchone()[0] #(1,)\r\n        cursor.execute(\'select notesid,title,created_at from notesdata where userid=%s\',[user_id])\r\n        allnotesdata=cursor.fetchall() #[(1,\'python\',2026-11-15),(),()...]\r\n        print(allnotesdata)\r\n        cursor.close()\r\n    except Exception as e:\r\n        print(\'MUSQL ERROR\',str(e))\r\n        flash(\'could not fetch notes details\')\r\n        return redirect(url_for(\'dashboard\'))\r\n    else:\r\n        return render_template(\'viewallnotes.html\',allnotesdata=allnotesdata)\r\n  \r\n\r\n#view notes page\r\n@app.route(\'/viewnotes/<nid>\',methods=[\'GET\'])\r\ndef viewnotes(nid):\r\n    if not session.get(\'user\'):\r\n        flash(\'please login first\')\r\n        return redirect(url_for(\'login\'))\r\n    try:\r\n        useremail=session.get(\'user\')\r\n        cursor=mydb.cursor(buffered=True)\r\n        cursor.execute(\'select userid from userdata where useremail=%s\',[useremail])\r\n        user_id=cursor.fetchone()[0] #(1,)\r\n        cursor.execute(\'select notesid,title,description,created_at from notesdata where userid=%s and notesid=%s\',[user_id,nid])\r\n        notesdata=cursor.fetchone() #[(1,\'python\',2026-12-21]\r\n        print(notesdata)\r\n        cursor.close()\r\n    except Exception as e:\r\n        print(\'MUSQL ERROR\',str(e))\r\n        flash(\'could not fetch notes details\')\r\n        return redirect(url_for(\'dashboard\'))\r\n    else:\r\n        return render_template(\'viewnotes.html\',notesdata=notesdata)\r\n\r\n#delete page\r\n@app.route(\'/deletenotes/<nid>\',methods=[\'GET\'])\r\ndef deletenotes(nid):\r\n    if not session.get(\'user\'):\r\n        flash(\"please login first\")\r\n        return redirect(url_for(\'login\'))\r\n    try:\r\n        useremail=session.get(\'user\')\r\n        cursor=mydb.cursor(buffered=True)\r\n        cursor.execute(\'select userid from userdata where useremail=%s\',[useremail])\r\n        user_id=cursor.fetchone()[0] #(1,..)\r\n        cursor.execute(\'delete from notesdata where userid=%s and notesid=%s\',[user_id,nid])\r\n        mydb.commit()\r\n        cursor.close()\r\n    except Exception as e:\r\n        print(\'Mysql Error:\',str(e))\r\n        flash(\'could not delete notes details\')\r\n        return redirect(url_for(\'viewallnotes\'))\r\n    else:\r\n        flash(\'notes deleted succcessfully\')\r\n        return redirect(url_for(\'viewallnotes\'))  \r\n\r\n#update page\r\n@app.route(\'/updatenotes/<nid>\',methods=[\'GET\',\'POST\'])\r\ndef updatenotes(nid):\r\n    if not session.get(\'user\'):\r\n        flash(\"please login first\")\r\n        return redirect(url_for(\'login\'))\r\n    try:\r\n        useremail=session.get(\'user\')\r\n        cursor=mydb.cursor(buffered=True)\r\n        cursor.execute(\'select userid from userdata where useremail=%s\',[useremail])\r\n        user_id=cursor.fetchone()[0] #(1,)\r\n        cursor.execute(\'select notesid,title,description,created_at from notesdata where userid=%s and notesid=%s\',[user_id,nid])\r\n        stored_notesdata=cursor.fetchone() #[(1,\'python\',2026-12-21]\r\n        print(stored_notesdata)\r\n        cursor.close()\r\n    except Exception as e:\r\n        print(\'MySQL ERROR\',str(e))\r\n        flash(\'could not fetch notes details\')\r\n        return redirect(url_for(\'dashboard\'))\r\n    else:\r\n        if request.method==\'POST\':\r\n            update_title=request.form[\'title\']\r\n            update_desc=request.form[\'description\']\r\n            try:\r\n                cursor=mydb.cursor(buffered=True)\r\n                cursor.execute(\'update notesdata set title=%s,description=%s where notesid=%s and userid=%s\',[update_title,update_desc,nid,user_id])\r\n                mydb.commit()\r\n                cursor.close()\r\n            except Exception as e:\r\n                print(\"Mysql Error:\",str(e))\r\n                flash(\"could not update notes details\")\r\n                return redirect(url_for(\'updatenotes\',nid=nid))\r\n            else:\r\n                flash(\"Notes updated successfully\")\r\n                return redirect(url_for(\'updatenotes\',nid=nid))\r\n        return render_template(\'updatenotes.html\',stored_notesdata=stored_notesdata)\r\n\r\n#excel page\r\n@app.route(\'/Getexceldata\',methods=[\'GET\'])\r\ndef Getexceldata():\r\n    if not session.get(\'user\'):\r\n        flash(\"please login first\")\r\n        return redirect(url_for(\'login\'))\r\n    try:\r\n        useremail=session.get(\'user\')\r\n        cursor=mydb.cursor(buffered=True)\r\n        cursor.execute(\'select userid from userdata where useremail=%s\',[useremail])\r\n        user_id=cursor.fetchone()[0] #(1,)\r\n        cursor.execute(\'select notesid,title,created_at from notesdata where userid=%s\',[user_id])\r\n        stored_allnotesdata=cursor.fetchall() #[(1,\'python\',2026-11-15),(),()...]\r\n        print(stored_allnotesdata)\r\n        cursor.close()\r\n    except Exception as e:\r\n        print(\'MUSQL ERROR\',str(e))\r\n        flash(\'could not fetch notes details\')\r\n        return redirect(url_for(\'dashboard\'))\r\n    else:\r\n        notesdata=[list(i) for i in stored_allnotesdata]\r\n        columns=[\'Noteid\',\'Title\',\'Description\',\'Created_at\']\r\n        notesdata.insert(0,columns)\r\n        return excel.make_response_from_array(notesdata,\'xlsx\',file_name=\'Notedata\')\r\n\r\n\r\n#upload file\r\n@app.route(\'/fileupload\',methods=[\'GET\',\'POST\'])\r\ndef fileupload():\r\n    if not session.get(\'user\'):\r\n        flash(\"please login first\")\r\n        return redirect(url_for(\'login\'))\r\n    if request.method==\'POST\':\r\n        filedata=request.files[\'file\']\r\n        fname=filedata.filename\r\n        fdata=filedata.read()\r\n        try:\r\n            useremail=session.get(\'user\')\r\n            cursor=mydb.cursor(buffered=True)\r\n            cursor.execute(\'select userid from userdata where useremail=%s\',[useremail])\r\n            user_id=cursor.fetchone()[0]\r\n            cursor.execute(\'insert into filesdata(filename,filedata,userid) values(%s,%s,%s)\',[fname,fdata,user_id])\r\n            mydb.commit()\r\n            cursor.close()\r\n        except Exception as e:\r\n            print(\'MySQL ERROR\',str(e))\r\n            flash(\'could not upload a file\')\r\n            return redirect(url_for(\'fileupload\'))\r\n        else:\r\n            flash(\'upload the file successfully\')\r\n            return redirect(url_for(\'fileupload\'))\r\n    return render_template(\'uploadfile.html\')\r\n\r\n\r\n\r\n\r\n            \r\n\r\n\r\n\r\n   \r\n\r\n\r\n    \r\n  \r\n\r\n\r\n\r\nif __name__==\'__main__\':\r\n    app.run(debug=True,use_reloader=True)\r\n\r\n    \r\n    \r\n\r\n\r\n\r\n\r\n           \r\n\r\n\r\n\r\n\r\n\r\n','2026-12-16 22:51:23',1);
/*!40000 ALTER TABLE `filesdata` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `notesdata`
--

DROP TABLE IF EXISTS `notesdata`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `notesdata` (
  `notesid` int unsigned NOT NULL AUTO_INCREMENT,
  `title` longtext,
  `description` longtext,
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  `userid` int unsigned DEFAULT NULL,
  PRIMARY KEY (`notesid`),
  KEY `userid` (`userid`),
  CONSTRAINT `notesdata_ibfk_1` FOREIGN KEY (`userid`) REFERENCES `userdata` (`userid`)
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `notesdata`
--

LOCK TABLES `notesdata` WRITE;
/*!40000 ALTER TABLE `notesdata` DISABLE KEYS */;
INSERT INTO `notesdata` VALUES (1,'python','python is a easy programming language.it is easy to build the web application.','2026-12-14 22:30:39',1),(4,'java','java is a complex programming language among the all programming language.we can build the \r\ncomplex web application the high security.','2026-12-16 00:57:12',1);
/*!40000 ALTER TABLE `notesdata` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `userdata`
--

DROP TABLE IF EXISTS `userdata`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `userdata` (
  `userid` int unsigned NOT NULL AUTO_INCREMENT,
  `username` varchar(20) NOT NULL,
  `useremail` varchar(30) NOT NULL,
  `userpassword` varchar(30) NOT NULL,
  PRIMARY KEY (`userid`),
  UNIQUE KEY `useremail` (`useremail`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `userdata`
--

LOCK TABLES `userdata` WRITE;
/*!40000 ALTER TABLE `userdata` DISABLE KEYS */;
INSERT INTO `userdata` VALUES (1,'srikanth','kondasrikanth2006@gmail.com','sri');
/*!40000 ALTER TABLE `userdata` ENABLE KEYS */;
UNLOCK TABLES;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-12-18 19:10:35
