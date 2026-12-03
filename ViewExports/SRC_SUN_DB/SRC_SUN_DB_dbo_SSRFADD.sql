
CREATE VIEW [dbo].[SSRFADD] as 
	select 
		[SUN_DB],
		[ADD_CODE],
		[LOOKUP],
		[UPDATED],
		[ADDRESS_1],
		[ADDRESS_2],
		[ADDRESS_3],
		[ADDRESS_4],
		[ADDRESS_5],
		[ADDRESS_6],
		[TELEPHONE],
		[CONTACT],
		[TELEX],
		[COMMENT_1],
		[USER_AREA],
		[COMMENT_2],
		[E_MAIL],
		[WEB_PAGE] 
	from AW_SRC.[sun].[SSRFADD]

