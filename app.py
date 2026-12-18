from flask import Flask,request,redirect,url_for,render_template,flash,session,send_file,jsonify
from io import BytesIO
import flask_excel as excel
from flask_session import Session #it is the security layer for created session
#session in flask is a dictionary like object
from otp import generateotp #function names
from cmail import send_mail
from stoken import endata,dndata #function names
import re #it is used for the form validations 


#mysql connection
from mysql.connector import (connection)
mydb=connection.MySQLConnection(user='root', host='localhost',password='srikanth',database='snm')

app=Flask(__name__)
excel.init_excel(app) #initizations of flask app 
app.secret_key="code8585"

app.config['SESSION_TYPE']='filesystem'
#session app integration
Session(app)



#welcome page
@app.route('/',methods=['GET'])
def Home():
    return render_template('welcome.html')

#register page
@app.route('/register',methods=['GET','POST'])
def register():
    if request.method=='POST':
        username=request.form['username']
        useremail=request.form['useremail']
        userpassword=request.form['userpassword']
        try:
            cursor=mydb.cursor(buffered=True)
            cursor.execute('select count(*) from userdata where useremail=%s',[useremail])
            email_count=cursor.fetchone()[0]
            cursor.close()
        except Exception as e:
            print('Error',str(e))
            flash('could not verify email')
            return redirect(url_for('register'))
        else:
            if email_count==0:
                genotp=generateotp() #calling the function
                userdetails={'username':username,'useremail':useremail,'userpassword':userpassword,'userotp':genotp}
                subject='User validation OTP for SNM'
                body=f'Use the Given OTP {genotp}'
                send_mail(to=useremail,subject=subject,body=body)
                # flash("OTP has been sent to the mail")
                return redirect(url_for('otpverify',serverdata=endata(data=userdetails)))
            elif email_count==1:
                flash('Email already exists')
                return redirect(url_for('register'))
    return render_template('registerform.html')


#otp page
@app.route('/otpverify/<serverdata>',methods=['GET','POST'])
def otpverify(serverdata):
    if request.method=='POST':
        try:
            user_details=dndata(data=serverdata) #{'username':username,'useremail':useremail,'userpassword':userpassword,'userotp':genotp}
        except Exception as e:
            print("Error in deserilazing data",str(e))
            return redirect(url_for('register'))
        userotp=request.form['otp']
        if user_details['userotp']==userotp:
            try:
                #DB connection
                cursor=mydb.cursor(buffered=True) #cursor is used to interact with mysql server
                cursor.execute('insert into userdata(username,useremail,userpassword) values(%s,%s,%s)',[user_details['username'],user_details
                ['useremail'],user_details['userpassword']])
                mydb.commit() #to save the insert commands permenantly
                cursor.close()
            except Exception as e:
                print('MYSQL ERROR',str(e))
                flash('cannot store the details')
                return redirect(url_for('otpverify',serverdata=serverdata))
            else:
                flash('User registered successfully')
                return 'login'

        else:
            flash('OTP was wrong Please enter again')
    return render_template('otp.html')


#login page
@app.route('/login',methods=['GET','POST'])
def login():
    if request.method=='POST':
        login_useremail=request.form['useremail']
        login_userpassword=request.form['userpassword']
        try:
            cursor=mydb.cursor(buffered=True)
            cursor.execute('select count(*) from userdata where useremail=%s',[login_useremail])
            email_count=cursor.fetchone() #(1,) or (0,)
            
        except Exception as e:
            print('MYSQL ERROR',str(e))
            flash('could not verified your email ')
            return redirect(url_for('login'))
        else:
            if email_count[0] > 0:
                cursor.execute('select userpassword from userdata where useremail=%s',[login_useremail])
                stored_password=cursor.fetchone() #(12345,)
                cursor.close()
                if stored_password[0]==login_userpassword:
                    print(session,'before session')
                    #creating a session
                    session['user']=login_useremail #sessions are key value pairs 
                    print(session,'after session')

                    return redirect(url_for('dashboard'))
                else:
                    flash('password was wrong')
                    return redirect(url_for('login'))
            elif email_count[0]<=0:
                flash('no email is found pls check')
                return redirect(url_for('login'))
        
    return render_template('login.html')

#dashboard page
@app.route('/dashboard',methods=['GET'])
def dashboard():
    if not session.get('user'):
        flash('please login first')
        return redirect(url_for('login'))
    return render_template('dashboard.html')


#addnotes pages
@app.route('/addnotes',methods=['GET','POST'])
def addnotes():
    if not session.get('user'):
        flash("please login first")
        return redirect(url_for('login'))
    if request.method=='POST':
       notes_title=request.form['title']
       notes_desc=request.form['description']
       try:
        useremail=session.get('user')
        cursor=mydb.cursor(buffered=True)
        #buffered=True it tells mysql connector to fetch the complete query result and store it in memory immediately,instead of fetching rows gradually.
        cursor.execute('select userid from userdata where useremail=%s',[useremail])
        user_id=cursor.fetchone()[0] #(1, ) (0, )
        cursor.execute('insert into notesdata(title,description,userid) values(%s,%s,%s)',[notes_title,notes_desc,user_id])
        #%s is a parameter placeholder to dynamically pass user input into sql queries.str,int,float-->%s
        mydb.commit()
        cursor.close()
       except Exception as e:
        print('MYSQL ERROR',str(e))
        flash('could not save the notes')
        return redirect(url_for('addnotes'))
       else:
        flash('Notes details successfully stored')
        return redirect(url_for('addnotes'))
    return render_template('addnotes.html')


#viewallnotes page
@app.route('/viewallnotes',methods=['GET'])
def viewallnotes():
    if not session.get('user'):
        flash("please login first")
        return redirect(url_for('login'))
    try:
        useremail=session.get('user')
        cursor=mydb.cursor(buffered=True)
        cursor.execute('select userid from userdata where useremail=%s',[useremail])
        user_id=cursor.fetchone()[0] #(1,)
        cursor.execute('select notesid,title,created_at from notesdata where userid=%s',[user_id])
        allnotesdata=cursor.fetchall() #[(1,'python',2026-11-15),(),()...]
        print(allnotesdata)
        cursor.close()
    except Exception as e:
        print('MUSQL ERROR',str(e))
        flash('could not fetch notes details')
        return redirect(url_for('dashboard'))
    else:
        return render_template('viewallnotes.html',allnotesdata=allnotesdata)
  

#view notes page
@app.route('/viewnotes/<nid>',methods=['GET'])
def viewnotes(nid):
    if not session.get('user'):
        flash('please login first')
        return redirect(url_for('login'))
    try:
        useremail=session.get('user')
        cursor=mydb.cursor(buffered=True)
        cursor.execute('select userid from userdata where useremail=%s',[useremail])
        user_id=cursor.fetchone()[0] #(1,)
        cursor.execute('select notesid,title,description,created_at from notesdata where userid=%s and notesid=%s',[user_id,nid])
        notesdata=cursor.fetchone() #[(1,'python',2026-12-21]
        print(notesdata)
        cursor.close()
    except Exception as e:
        print('MUSQL ERROR',str(e))
        flash('could not fetch notes details')
        return redirect(url_for('dashboard'))
    else:
        return render_template('viewnotes.html',notesdata=notesdata)

#delete page
@app.route('/deletenotes/<nid>',methods=['GET'])
def deletenotes(nid):
    if not session.get('user'):
        flash("please login first")
        return redirect(url_for('login'))
    try:
        useremail=session.get('user')
        cursor=mydb.cursor(buffered=True)
        cursor.execute('select userid from userdata where useremail=%s',[useremail])
        user_id=cursor.fetchone()[0] #(1,..)
        cursor.execute('delete from notesdata where userid=%s and notesid=%s',[user_id,nid])
        mydb.commit()
        cursor.close()
    except Exception as e:
        print('Mysql Error:',str(e))
        flash('could not delete notes details')
        return redirect(url_for('viewallnotes'))
    else:
        flash('notes deleted succcessfully')
        return redirect(url_for('viewallnotes'))  

#update page
@app.route('/updatenotes/<nid>',methods=['GET','POST'])
def updatenotes(nid):
    if not session.get('user'):
        flash("please login first")
        return redirect(url_for('login'))
    try:
        useremail=session.get('user')
        cursor=mydb.cursor(buffered=True)
        cursor.execute('select userid from userdata where useremail=%s',[useremail])
        user_id=cursor.fetchone()[0] #(1,)
        cursor.execute('select notesid,title,description,created_at from notesdata where userid=%s and notesid=%s',[user_id,nid])
        stored_notesdata=cursor.fetchone() #[(1,'python',2026-12-21]
        print(stored_notesdata)
        cursor.close()
    except Exception as e:
        print('MySQL ERROR',str(e))
        flash('could not fetch notes details')
        return redirect(url_for('dashboard'))
    else:
        if request.method=='POST':
            update_title=request.form['title']
            update_desc=request.form['description']
            try:
                cursor=mydb.cursor(buffered=True)
                cursor.execute('update notesdata set title=%s,description=%s where notesid=%s and userid=%s',[update_title,update_desc,nid,user_id])
                mydb.commit()
                cursor.close()
            except Exception as e:
                print("Mysql Error:",str(e))
                flash("could not update notes details")
                return redirect(url_for('updatenotes',nid=nid))
            else:
                flash("Notes updated successfully")
                return redirect(url_for('updatenotes',nid=nid))
        return render_template('updatenotes.html',stored_notesdata=stored_notesdata)

#excel page
@app.route('/Getexceldata',methods=['GET'])
def Getexceldata():
    if not session.get('user'):
        flash("please login first")
        return redirect(url_for('login'))
    try:
        useremail=session.get('user')
        cursor=mydb.cursor(buffered=True)
        cursor.execute('select userid from userdata where useremail=%s',[useremail])
        user_id=cursor.fetchone()[0] #(1,)
        cursor.execute('select notesid,title,created_at from notesdata where userid=%s',[user_id])
        stored_allnotesdata=cursor.fetchall() #[(1,'python',2026-11-15),(),()...]
        print(stored_allnotesdata)
        cursor.close()
    except Exception as e:
        print('MUSQL ERROR',str(e))
        flash('could not fetch notes details')
        return redirect(url_for('dashboard'))
    else:
        notesdata=[list(i) for i in stored_allnotesdata]
        columns=['Noteid','Title','Description','Created_at']
        notesdata.insert(0,columns)
        return excel.make_response_from_array(notesdata,'xlsx',file_name='Notedata')


#upload file
@app.route('/fileupload',methods=['GET','POST'])
def fileupload():
    if not session.get('user'):
        flash("please login first")
        return redirect(url_for('login'))
    if request.method=='POST':
        filedata=request.files['file']
        fname=filedata.filename
        fdata=filedata.read()
        try:
            useremail=session.get('user')
            cursor=mydb.cursor(buffered=True)
            cursor.execute('select userid from userdata where useremail=%s',[useremail])
            user_id=cursor.fetchone()[0]
            cursor.execute('insert into filesdata(filename,filedata,userid) values(%s,%s,%s)',[fname,fdata,user_id])
            mydb.commit()
            cursor.close()
        except Exception as e:
            print('MySQL ERROR',str(e))
            flash('could not upload a file')
            return redirect(url_for('fileupload'))
        else:
            flash('upload the file successfully')
            return redirect(url_for('fileupload'))
    return render_template('uploadfile.html')

#viewall files page
@app.route('/viewallfiles',methods=['GET'])
def viewallfiles():
    if not session.get('user'):
        flash("please login first")
        return redirect(url_for('login'))
    try:
        useremail=session.get('user')
        cursor=mydb.cursor(buffered=True)
        cursor.execute('select userid from userdata where useremail=%s',[useremail])
        user_id=cursor.fetchone()[0] #(1,)
        cursor.execute('select fileid,filename,created_at from filesdata where userid=%s',[user_id])
        allfilesdata=cursor.fetchall() #[(1,'python',2026-11-15),(),()...]
        print(allfilesdata)
        cursor.close()
    except Exception as e:
        print('MUSQL ERROR',str(e))
        flash('could not fetch files details')
        return redirect(url_for('dashboard'))
    else:
        return render_template('viewallfiles.html',allfilesdata=allfilesdata)

#view files page
@app.route('/viewfile/<fid>',methods=['GET'])
def viewfile(fid):
    if not session.get('user'):
        flash("please login first")
        return redirect(url_for('login'))
    try:
        useremail=session.get('user')
        cursor=mydb.cursor(buffered=True)
        cursor.execute('select userid from userdata where useremail=%s',[useremail])
        user_id=cursor.fetchone()[0] #(1,)
        cursor.execute('select fileid,filename,filedata,created_at from filesdata where userid=%s and fileid=%s',[user_id,fid])
        stored_filesdata=cursor.fetchone() #[(1,'python','filedata',2026-11-15)]
        cursor.close()
    except Exception as e:
        print('MUSQL ERROR',str(e))
        flash('could not fetch files details')
        return redirect(url_for('dashboard'))
    else:
        filename=stored_filesdata[1]
        bytes_array=BytesIO(stored_filesdata[2])
        return send_file(bytes_array,as_attachment=False,download_name=filename)
        #download_name should use the same in any where
        #as_attachment is used to download the file

#download page
@app.route('/downloadfile/<fid>',methods=['GET'])
def downloadfile(fid):
    if not session.get('user'):
        flash("please login first")
        return redirect(url_for('login'))
    try:
        useremail=session.get('user')
        cursor=mydb.cursor(buffered=True)
        cursor.execute('select userid from userdata where useremail=%s',[useremail])
        user_id=cursor.fetchone()[0] #(1,)
        cursor.execute('select fileid,filename,filedata,created_at from filesdata where userid=%s and fileid=%s',[user_id,fid])
        stored_filesdata=cursor.fetchone() #[(1,'python','filedata',2026-11-15)]
        cursor.close()
    except Exception as e:
        print('MUSQL ERROR',str(e))
        flash('could not fetch files details')
        return redirect(url_for('dashboard'))
    else:
        filename=stored_filesdata[1]
        bytes_array=BytesIO(stored_filesdata[2])
        return send_file(bytes_array,as_attachment=True,download_name=filename)

#delete file page
@app.route('/deletefile/<fid>',methods=['GET'])
def deletefile(fid):
    if not session.get('user'):
        flash("please login first")
        return redirect(url_for('login'))
    try:
        useremail=session.get('user')
        cursor=mydb.cursor(buffered=True)
        cursor.execute('select userid from userdata where useremail=%s',[useremail])
        user_id=cursor.fetchone()[0] #(1,)
        cursor.execute('delete from filesdata where userid=%s and fileid=%s',[user_id,fid])
        stored_filesdata=cursor.fetchone() #[(1,'python','filedata',2026-11-15)]
        mydb.commit()
        cursor.close()
    except Exception as e:
        print('MUSQL ERROR',str(e))
        flash('could not delete files details')
        return redirect(url_for('viewallfiles'))
    else:
        flash('file deleted successfully!')
        return redirect(url_for('viewallfiles'))

#search page
@app.route('/search',methods=['GET'])
def search():
    if not session.get('user'):
        flash('please login first')
        return redirect(url_for('login'))
    try:
        searchdata=request.args.get('search')
        strg=['A-Za-z0-9']
        pattern=re.compile(f'^{strg}',re.IGNORECASE) #^ it is used for valid the form  enter the data from starting onwords with the space in the search button

        if pattern.match(searchdata):
            try:
                cursor=mydb.cursor(buffered=True)
                cursor.execute('select notesid,title,created_at from notesdata where notesid like %s or title like %s or description like %s  or  created_at like %s',
                [searchdata+'%',searchdata+'%',searchdata+'%',searchdata+'%'])
                allnotesdata=cursor.fetchall()
                print(allnotesdata)
                cursor.close()
            except Exception as e:
                print('MySQL ERROR',str(e))
                flash('could not fetch notes details')
                return redirect(url_for('dashboard'))
            else:
                return render_template('viewallnotes.html',allnotesdata=allnotesdata)
        else:
            flash('invalid search data')
            return redirect(url_for('dashboard'))       
    except Exception as e:
        print('MySQL ERROR',str(e))
        flash('could not search notes details')
        return redirect(url_for('dashboard'))

#logout page
@app.route('/logout',methods=['GET'])
def logout():
    if not session.get('user'):
        flash('please login first')
        return redirect(url_for('login'))
    try:
        session.pop('user')
        flash('user logged out successfully!')
        return redirect(url_for('login'))
    except Exception as e:
        print('ERROR',str(e))
        flash('could not logout')
        return redirect(url_for('dashboard'))

#forgot password
@app.route('/forgotpassword',methods=['GET','POST'])
def forgotpassword():
    if request.method=='POST':
        forgot_email=request.form['useremail']
        try:
            cursor=mydb.cursor(buffered=True)
            cursor.execute('select count(*) from userdata where useremail=%s',[forgot_email])
            email_count=cursor.fetchone()[0] #(1,)(0,)
            if email_count==1:
                subject=f'Use the reset link for forgotpassword SNM App'
                body=f"click the reset link{url_for('newpassword',data=endata(forgot_email),_external=True)}"
                #_external=True for the links for purpose
                send_mail(to=forgot_email,subject=subject,body=body)
            elif email_count==0:
                flash('Email not found please check')
                return redirect(url_for('forgotpassword'))
        except Exception as e:
            print('Error',str(e))
            flash('could not sent the link')
            return redirect(url_for('forgotpassword'))
        else:
            flash('Reset-link has been sent to given email')
            return redirect(url_for('forgotpassword'))
    return render_template('forgetpassword.html')

#newpassword page
@app.route('/newpassword/<data>',methods=['GET','PUT'])
def newpassword(data):
    try:
        forgot_email=dndata(data)
    except Exception as e:
        flash('could not verify email')
        return redirect(url_for('newpassword',data=data))
    else:
        if request.method=='PUT':
            newpassword=request.get_json()['newpassword']
            try:
                cursor=mydb.cursor(buffered=True)
                cursor.execute('update userdata set userpassword=%s where useremail=%s',[newpassword,forgot_email])
                mydb.commit()
                cursor.close()
            except Exception as e:
                print('Error',str(e))
                flash('could not update password in DB')
                return redirect(url_for('newpassword',data=data))
            else:
                flash('password updated successfully!')
                return jsonify({'status':'success','message':'ok'})
    return render_template('newpassword.html',data=data)
        



if __name__=='__main__':
    app.run(debug=True,use_reloader=True)

       




            



   


    
  




    
    




           





