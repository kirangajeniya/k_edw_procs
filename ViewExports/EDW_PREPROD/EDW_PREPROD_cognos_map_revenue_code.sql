CREATE VIEW cognos.map_revenue_code as
  SELECT  arc.old_be_id AS be_id ,
            arc.START_DATE ,
            arc.END_DATE ,
            ISNULL(arcg.be_id ,'1') AS REV_CD_GROUPING ,
            ISNULL(mrc.REV_CD_GROUPING_NAME,'Uncoded') AS REV_CD_GROUPING_NAME,
            ISNULL(mrc.REV_CD_GROUPING_CD,'-9999') AS REV_CD_GROUPING_CD ,
            arc.be_id AS REV_CD ,
            arc.be_name AS REV_CD_NAME ,
            arc.REV_CD_CD
    FROM    EDW_PREPROD.cognos.att_rev_cd arc LEFT JOIN 
			EDW_PREPROD.dbo.MAP_REVENUE_CODE mrc ON arc.old_be_id = mrc.BE_ID AND mrc.END_DATE = '9999-12-31'
            LEFT JOIN EDW_PREPROD.cognos.att_rev_cd_grouping arcg ON arcg.old_be_id = mrc.REV_CD_GROUPING AND arcg.end_date = '9999-12-31'
		    
		
		WHERE    
            arc.end_date = '9999-12-31'
