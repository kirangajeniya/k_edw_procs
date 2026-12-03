
CREATE VIEW openbox_insight.[stage_claim_event] AS

    /**********************************************************************************
	**		Name:	lloyds.stage_event
	**		Desc:	A view to pull all Lloyd's claim event information
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		03/28/2012		Jeff Devine		Initial version
	**
	**		
	**********************************************************************************/

    SELECT  ISNULL(claim_event_mapping_key, row_number() OVER ( ORDER BY row_key )) AS claim_event_mapping_key ,
            external_key ,
            event_code ,
            event_description ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(
				HashBytes('SHA1',( event_code + event_description ))),3, 32) AS hash_value
    FROM (     
		SELECT
			ce.claim_event_mapping_key ,
			te.lEventKey as external_key ,
			te.lEventKey as row_key ,
			te.sEventCode as event_code ,
			te.sEventDesc as event_description ,
			s.source_key ,
			s.source_name
		FROM
			AW_SRC.openbox_insight.TypeOfEvent te
		CROSS JOIN
			INSIGHT..sources s
		LEFT JOIN
			INSIGHT.mapping.claim_events ce
				ON ce.event_code = te.sEventCode
				AND ce.source_key = s.source_key
		WHERE
			s.source_name = 'OPENBOX'
	) source_data  
    
   
    


