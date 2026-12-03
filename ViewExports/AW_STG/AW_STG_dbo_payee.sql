
CREATE VIEW [dbo].[payee]
AS
    
    SELECT  
        payee_mapping_key ,
        external_key ,
        source_key ,
        payee_reference ,
        payee_code ,
        payee_name ,
        to_be_known_as ,
        DnB_number ,
        address_key ,
        AM_best_rating ,
        annual_revenue ,
        CIF_number ,
        fortune_500 ,
        capital ,
        NIF_number ,
        NAIC_code ,
        hash_value 
    FROM 
        openbox_insight.stage_payee (NOLOCK)
        

