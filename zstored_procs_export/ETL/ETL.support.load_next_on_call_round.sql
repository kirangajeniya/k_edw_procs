-- Database: ETL
-- Schema: support
-- Procedure: load_next_on_call_round


CREATE PROC [support].[load_next_on_call_round]
AS 
    BEGIN

        DECLARE @vn_contact_key AS INT 

        DECLARE cr_on_call_users CURSOR
        FOR
            SELECT  contact_key
            FROM    support.contact c
            WHERE   on_call_user = 1
            ORDER BY contact_key   

        OPEN cr_on_call_users    
    
        FETCH NEXT     
	 FROM cr_on_call_users     
	 INTO @vn_contact_key   
        
        WHILE ( @@FETCH_STATUS = 0 ) 
            BEGIN    
    
                UPDATE  support.on_call_schedule
                SET     contact_key = @vn_contact_key
                WHERE   on_call_schedule_key = ( SELECT TOP 1
                                                        on_call_schedule_key
                                                 FROM   support.on_call_schedule
                                                 WHERE  contact_key IS NULL
                                                 ORDER BY on_call_schedule_key ASC
                                               )
             
                  
                FETCH NEXT     
 FROM cr_on_call_users     
 INTO @vn_contact_key
    
            END    
    
        CLOSE cr_on_call_users    
        DEALLOCATE cr_on_call_users    


    END

