-- Database: EARNINGS
-- Schema: dbo
-- Procedure: tbl_ep_gp_restrictions


CREATE PROC tbl_ep_gp_restrictions
    (
      @ps_on_off AS VARCHAR(10)
    )
AS 
    BEGIN 
        
        IF ( @ps_on_off = 'ON' ) 
            BEGIN
                DENY SELECT ON tbl_ep_gp TO CognosUser
            END
       
       
        IF ( @ps_on_off = 'OFF' ) 
            BEGIN
                GRANT SELECT ON tbl_ep_gp TO CognosUser
            END        

    END 