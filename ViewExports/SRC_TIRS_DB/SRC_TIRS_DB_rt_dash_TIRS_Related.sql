
CREATE  VIEW [rt].[dash_TIRS_Related] as   
        SELECT  h1.contract_nbr AS sub_nbr ,    
                h1.und_yr AS sub_yr ,    
                h1.related_key AS sub_related ,    
                h1.ContractType AS sub_Type ,    
                h1.trty_nm AS sub_nm ,    
                h1.Region AS sub_Region ,    
                h2.contract_nbr ,    
                h2.und_yr ,    
                h2.trty_key ,    
                h2.ContractType ,    
                h2.trty_nm ,    
                CASE WHEN h1.Region = 'USA'    
                     THEN 'http://portal.awacgbl.com/intranet/americas/rein/SubmissionDetails.aspx?contract_nbr='    
                          + h1.contract_nbr    
                     ELSE 'http://portal.awacgbl.com/intranet/rein/SubmissionDetails.aspx?contract_nbr='    
                          + h1.contract_nbr    
                END AS subLink ,    
                CASE WHEN h1.Region = 'USA'    
                     THEN 'http://portal.awacgbl.com/intranet/americas/rein/ContractDetails.aspx?contract_nbr='    
                          + h2.contract_nbr    
                     ELSE 'http://portal.awacgbl.com/intranet/rein/ContractDetails.aspx?contract_nbr='    
                          + h2.contract_nbr    
                END AS trtyLink ,    
                h1.contract_nbr AS subRelated ,    
                h2.contract_nbr AS trtyRelated       
        FROM    EDW_Staging.dbo.dash_TIRS_Header (NOLOCK) h1    
                LEFT OUTER JOIN EDW_Staging.dbo.dash_TIRS_Header (NOLOCK) h2 ON h1.related_key = h2.trty_key    
        WHERE   h1.ContractType = 'Submission'    
                AND h2.ContractType = 'Treaty' --and




