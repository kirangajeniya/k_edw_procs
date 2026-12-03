
CREATE VIEW kalido.att_authorized_flg
AS

    SELECT  AUTH_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            AUTH_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging..STG_CBE_Authorised; 
    

