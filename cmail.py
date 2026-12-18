import smtplib #inbuilt library
from email.message import EmailMessage #EmailMessage class is used to set the emailformat import email.message package
def send_mail(to,subject,body):
    #create a object to send mail from gemail to another person
    server=smtplib.SMTP_SSL('smtp.gmail.com',465) #connect the gmail server with port number
    #SMTP_SSL() it is used to high security of the email
    server.login('kondasrikanth2006@gmail.com','xypy xsbj efkl oeqi')
    msg=EmailMessage()
    msg['FROM']='kondasrikanth2006@gmail.com'
    msg['TO']=to
    msg['SUBJECT']=subject
    msg.set_content(body)
    server.send_message(msg)
    print('Mail sent')
    server.close()
    





   