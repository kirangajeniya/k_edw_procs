
CREATE VIEW dbo.VW_ATT_PLCY_SECT_DET_ADDITIONAL_TRAVEL_FIELDS
AS
    SELECT   att_plcy_sect_det_additional_travel_fields_key ,
            be_id ,
            cover_type ,
            furthest_travelling_country ,
            travel_region ,
            excess ,
            plan_type ,
            is_policy_holder_travelling ,
            start_date ,
            end_date ,
            source_key ,
            old_be_id ,
            plcy_sect_det_cd ,
            hash_value
    FROM EDW_PREPROD.COGNOS.ATT_PLCY_SECT_DET_ADDITIONAL_TRAVEL_FIELDS
            
            
            
