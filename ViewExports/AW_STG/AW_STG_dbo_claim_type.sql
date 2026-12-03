
CREATE VIEW [dbo].[claim_type]
  AS

SELECT  claim_type_mapping_key ,
            external_key ,
            claim_type_code ,
            claim_type_description ,
            source_key ,
            hash_value
    FROM    tirs_insight.stage_claim_type (NOLOCK)
    



