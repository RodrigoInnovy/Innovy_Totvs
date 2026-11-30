#include "totvs.ch"

#Define CRLF Chr(13) + Chr(10)

/*/{Protheus.doc} LeArqCV1CV2
Importa dados de Orçamento Contábil: CV2 (Cabeçalho) e CV1 (Itens) via arquivo TXT,
apresentando tela de conferência antes da confirmação e gravação.
@author João Pedro Baldasso
@since 23/03/2026
@version 2.0
@type User Function
/*/
User Function LeArqCV1CV2()
	Local aArea       := FWGetArea() As Array
	Local cInitFolder := GetTempPath() As Character
	Local cFileType   := "Arquivos texto (*.txt) | Todas extensoes (*.*)" As Character
	Local cTitle      := "Selecione o arquivo de importacao CV1/CV2" As Character
	Local lSaveDialog := .F. As Logical
	Local cChooseFile := "" As Character
	Local aCabecalhos := {} As Array
	Local aItens      := {} As Array
	Local lReadOk     := .F. As Logical

	If ! IsBlind()
		FWAlertInfo("Selecione o arquivo para importação do Orçamento.", "Importação Orçamento")

		cChooseFile := tFileDialog(;
			cFileType,;
			cTitle,;
			,;
			cInitFolder,;
			lSaveDialog;
		)

		If ! Empty(cChooseFile) .And. File(cChooseFile)
			Processa({|| lReadOk := readTxtFile(cChooseFile, @aCabecalhos, @aItens) }, "Lendo arquivo CV1/CV2...")

			If lReadOk
				If showPreviewDialog(cChooseFile, aCabecalhos, aItens)
					Processa({|| saveBudgetData(aCabecalhos, aItens) }, "Gravando Orçamento CV1/CV2...")
				Else
					FWAlertWarning("Importação cancelada pelo usuário.", "Cancelado")
				EndIf
			EndIf
		EndIf
	EndIf

	FWRestArea(aArea)
Return

/*/{Protheus.doc} readTxtFile
Realiza a leitura e validação estrutural do arquivo TXT de orçamento (CV2 e CV1).
@type Static Function
@author João Pedro Baldasso
@since 23/03/2026
@version 2.0
@param cChooseFile, Character, Caminho completo do arquivo TXT selecionado
@param aCabecalhos, Array, Array passado por referência para receber os cabeçalhos (CV2)
@param aItens, Array, Array passado por referência para receber os itens (CV1)
@return Logical, .T. se o arquivo foi lido sem erros e possui dados válidos
/*/
Static Function readTxtFile(cChooseFile As Character, aCabecalhos As Array, aItens As Array) As Logical
	Local lRet         := .F. As Logical
	Local nTotalLines  := 0 As Numeric
	Local cLine        := "" As Character
	Local nCurrentLine := 0 As Numeric
	Local aAllLines    := {} As Array
	Local aLineContent := {} As Array
	Local oFile        As Object
	Local nErros       := 0 As Numeric
	Local cLogErros    := "" As Character
	Local cTipoReg     := "" As Character

	oFile := FWFileReader():New(cChooseFile)

	If ! oFile:Open()
		FWAlertError("O arquivo não pôde ser aberto!", "Atenção")
		Return .F.
	EndIf

	If oFile:EoF()
		FWAlertError("O arquivo selecionado não possui conteúdo!", "Atenção")
		oFile:Close()
		Return .F.
	EndIf

	aAllLines   := oFile:GetAllLines()
	nTotalLines := Len(aAllLines)
	oFile:Close()

	ProcRegua(nTotalLines)

	For nCurrentLine := 1 To nTotalLines
		IncProc("Lendo linha " + cValToChar(nCurrentLine) + " de " + cValToChar(nTotalLines))

		cLine := AllTrim(aAllLines[nCurrentLine])

		If Empty(cLine)
			Loop
		EndIf

		While At(";;", cLine) > 0
			cLine := StrTran(cLine, ";;", "; ;")
		EndDo

		aLineContent := Separa(cLine, ";")

		Do While Len(aLineContent) < 20
			aAdd(aLineContent, "")
		EndDo

		cTipoReg := Upper(AllTrim(aLineContent[1]))

		Do Case
			//-------------------------------------------------------------
			// CAB = Cabeçalho CV2
			// CAB;ORCMTO;DESCRI;CALEND;MOEDA;REVISA
			//-------------------------------------------------------------
			Case cTipoReg == "CAB"
				aAdd(aCabecalhos, {;
					AllTrim(aLineContent[2]),; // [01] CV2_ORCMTO
					AllTrim(aLineContent[3]),; // [02] CV2_DESCRI
					AllTrim(aLineContent[4]),; // [03] CV2_CALEND
					AllTrim(aLineContent[5]),; // [04] CV2_MOEDA
					AllTrim(aLineContent[6]);  // [05] CV2_REVISA
				})

			//-------------------------------------------------------------
			// ITEM = Item CV1
			// ITEM;ORCMTO;CALEND;MOEDA;REVISA;SEQUEN;PERIOD;DTINI;DTFIM;
			//      VALOR;CT1INI;CT1FIM;CTTINI;CTTFIM;CTDINI;CTDFIM;CTHINI;CTHFIM;AT01DB;AT01CR
			//-------------------------------------------------------------
			Case cTipoReg == "ITEM"
				aAdd(aItens, {;
					AllTrim(aLineContent[2]),;                          // [01] CV1_ORCMTO
					AllTrim(aLineContent[3]),;                          // [02] CV1_CALEND
					AllTrim(aLineContent[4]),;                          // [03] CV1_MOEDA
					AllTrim(aLineContent[5]),;                          // [04] CV1_REVISA
					AllTrim(aLineContent[6]),;                          // [05] CV1_SEQUEN
					AllTrim(aLineContent[7]),;                          // [06] CV1_PERIOD
					CtoD(AllTrim(aLineContent[8])),;                    // [07] CV1_DTINI
					CtoD(AllTrim(aLineContent[9])),;                    // [08] CV1_DTFIM
					Val(StrTran(AllTrim(aLineContent[10]), ",", ".")),; // [09] CV1_VALOR
					AllTrim(aLineContent[11]),;                         // [10] CV1_CT1INI
					AllTrim(aLineContent[12]),;                         // [11] CV1_CT1FIM
					AllTrim(aLineContent[13]),;                         // [12] CV1_CTTINI
					AllTrim(aLineContent[14]),;                         // [13] CV1_CTTFIM
					AllTrim(aLineContent[15]),;                         // [14] CV1_CTDINI
					AllTrim(aLineContent[16]),;                         // [15] CV1_CTDFIM
					AllTrim(aLineContent[17]),;                         // [16] CV1_CTHINI
					AllTrim(aLineContent[18]),;                         // [17] CV1_CTHFIM
					AllTrim(aLineContent[19]),;                         // [18] CV1_AT01DB
					AllTrim(aLineContent[20]);                          // [19] CV1_AT01CR
				})

			Otherwise
				nErros++
				cLogErros += "Linha " + cValToChar(nCurrentLine) + ": tipo desconhecido [" + AllTrim(aLineContent[1]) + "]" + CRLF
		EndCase
	Next nCurrentLine

	If nErros > 0
		FWAlertError("Erros encontrados no arquivo:" + CRLF + cLogErros, "Erro na Leitura")
		Return .F.
	EndIf

	If Len(aCabecalhos) == 0
		FWAlertError("Nenhum cabeçalho (CAB) encontrado no arquivo.", "Arquivo Inválido")
		Return .F.
	EndIf

	lRet := .T.
Return lRet

/*/{Protheus.doc} showPreviewDialog
Exibe tela modal para conferência dos Cabeçalhos (CV2) e Itens (CV1) lidos do TXT,
permitindo ao usuário confirmar (OK) ou cancelar a gravação.
@type Static Function
@author João Pedro Baldasso
@since 23/03/2026
@version 2.0
@param cChooseFile, Character, Caminho do arquivo importado
@param aCabecalhos, Array, Lista de cabeçalhos CV2 lidos
@param aItens, Array, Lista de itens CV1 lidos
@return Logical, .T. se o usuário confirmou a gravação, .F. se cancelou
/*/
Static Function showPreviewDialog(cChooseFile As Character, aCabecalhos As Array, aItens As Array) As Logical
	Local lConfirmed := .F. As Logical
	Local nTotalVal  := 0 As Numeric
	Local nIndex     := 0 As Numeric
	Local aItensGrid := {} As Array
	Local cResumo    := "" As Character
	Local oModal     As Object
	Local oPanelMain As Object
	Local oPnlInfo   As Object
	Local oPnlCab    As Object
	Local oPnlItem   As Object
	Local oSayInfo   As Object
	Local oSayCab    As Object
	Local oSayItem   As Object
	Local oLbxCab    As Object
	Local oLbxItem   As Object
	Local oFontBold  As Object

	For nIndex := 1 To Len(aItens)
		nTotalVal += aItens[nIndex][9]
	Next nIndex

	If Len(aItens) > 0
		aItensGrid := aItens
	Else
		aAdd(aItensGrid, {"", "", "", "", "", "", CtoD(""), CtoD(""), 0, "", "", "", "", "", "", "", "", "", ""})
	EndIf

	cResumo := "Arquivo: " + AllTrim(cChooseFile) + "   |   " + ;
		"Cabeçalhos (CV2): " + cValToChar(Len(aCabecalhos)) + "   |   " + ;
		"Itens (CV1): " + cValToChar(Len(aItens)) + "   |   " + ;
		"Valor Total: R$ " + AllTrim(Transform(nTotalVal, "@E 999,999,999,999.99"))

	oFontBold := TFont():New("Arial", , -12, , .T.)

	oModal := FWDialogModal():New()
	oModal:SetEscClose(.T.)
	oModal:SetTitle("Conferência de Importação de Orçamento (CV2 / CV1)")
	oModal:SetSize(320, 560)
	oModal:CreateDialog()
	oModal:AddCloseButton({|| lConfirmed := .T., oModal:DeActivate() }, "Confirmar e Salvar")
	oModal:AddButton("Cancelar", {|| lConfirmed := .F., oModal:DeActivate() }, "Cancelar", , .T., .F., .T.)

	oPanelMain := oModal:GetPanelMain()

	// Painel superior com resumo do arquivo
	oPnlInfo := TPanelCss():New(, , , oPanelMain)
	oPnlInfo:SetCoors(TRect():New(0, 0, 24, 100))
	oPnlInfo:Align := CONTROL_ALIGN_TOP

	@ 006, 006 SAY oSayInfo PROMPT cResumo OF oPnlInfo SIZE 540, 012 PIXEL FONT oFontBold

	// Painel de Cabeçalhos (CV2)
	oPnlCab := TPanelCss():New(, , , oPanelMain)
	oPnlCab:SetCoors(TRect():New(0, 0, 180, 100))
	oPnlCab:Align := CONTROL_ALIGN_TOP

	@ 004, 006 SAY oSayCab PROMPT "Cabeçalhos do Orçamento (CV2)" OF oPnlCab SIZE 250, 010 PIXEL FONT oFontBold

	@ 016, 006 LISTBOX oLbxCab FIELDS HEADER ;
		"Orçamento", "Descrição", "Calendário", "Moeda", "Revisão" ;
		SIZE 545, 068 PIXEL OF oPnlCab

	oLbxCab:SetArray(aCabecalhos)
	oLbxCab:bLine := {|| { ;
		aCabecalhos[oLbxCab:nAt][1], ;
		aCabecalhos[oLbxCab:nAt][2], ;
		aCabecalhos[oLbxCab:nAt][3], ;
		aCabecalhos[oLbxCab:nAt][4], ;
		aCabecalhos[oLbxCab:nAt][5]  ;
	}}

	// Painel de Itens (CV1)
	oPnlItem := TPanelCss():New(, , , oPanelMain)
	oPnlItem:Align := CONTROL_ALIGN_ALLCLIENT

	@ 004, 006 SAY oSayItem PROMPT "Itens do Orçamento (CV1)" OF oPnlItem SIZE 250, 010 PIXEL FONT oFontBold

	@ 016, 006 LISTBOX oLbxItem FIELDS HEADER ;
		"Orçamento", "Calend.", "Moeda", "Revisão", "Seq.", "Período", ;
		"Dt. Início", "Dt. Fim", "Valor", ;
		"Conta Ini", "Conta Fim", "C.Custo Ini", "C.Custo Fim", ;
		"Item Ini", "Item Fim", "Cl.Vlr Ini", "Cl.Vlr Fim", ;
		"Ent.01 DB", "Ent.01 CR" ;
		SIZE 545, 130 PIXEL OF oPnlItem

	oLbxItem:SetArray(aItensGrid)
	oLbxItem:bLine := {|| { ;
		aItensGrid[oLbxItem:nAt][1], ;
		aItensGrid[oLbxItem:nAt][2], ;
		aItensGrid[oLbxItem:nAt][3], ;
		aItensGrid[oLbxItem:nAt][4], ;
		aItensGrid[oLbxItem:nAt][5], ;
		aItensGrid[oLbxItem:nAt][6], ;
		DtoC(aItensGrid[oLbxItem:nAt][7]), ;
		DtoC(aItensGrid[oLbxItem:nAt][8]), ;
		Transform(aItensGrid[oLbxItem:nAt][9], "@E 999,999,999,999.99"), ;
		aItensGrid[oLbxItem:nAt][10], ;
		aItensGrid[oLbxItem:nAt][11], ;
		aItensGrid[oLbxItem:nAt][12], ;
		aItensGrid[oLbxItem:nAt][13], ;
		aItensGrid[oLbxItem:nAt][14], ;
		aItensGrid[oLbxItem:nAt][15], ;
		aItensGrid[oLbxItem:nAt][16], ;
		aItensGrid[oLbxItem:nAt][17], ;
		aItensGrid[oLbxItem:nAt][18], ;
		aItensGrid[oLbxItem:nAt][19]  ;
	}}

	oModal:Activate()

Return lConfirmed

/*/{Protheus.doc} saveBudgetData
Grava os registros de Cabeçalho (CV2) e Itens (CV1) de forma transacionada e otimizada.
@type Static Function
@author João Pedro Baldasso
@since 23/03/2026
@version 2.0
@param aCabecalhos, Array, Lista de cabeçalhos CV2 a gravar
@param aItens, Array, Lista de itens CV1 a gravar
/*/
Static Function saveBudgetData(aCabecalhos As Array, aItens As Array)
	Local cFilCV2     := FWxFilial("CV2") As Character
	Local cFilCV1     := FWxFilial("CV1") As Character
	Local nTamOrcCV2  := TamSX3("CV2_ORCMTO")[1] As Numeric
	Local nTamCalCV2  := TamSX3("CV2_CALEND")[1] As Numeric
	Local nTamMoeCV2  := TamSX3("CV2_MOEDA")[1] As Numeric
	Local nTamRevCV2  := TamSX3("CV2_REVISA")[1] As Numeric
	Local nTamOrcCV1  := TamSX3("CV1_ORCMTO")[1] As Numeric
	Local nTamCalCV1  := TamSX3("CV1_CALEND")[1] As Numeric
	Local nTamMoeCV1  := TamSX3("CV1_MOEDA")[1] As Numeric
	Local nTamRevCV1  := TamSX3("CV1_REVISA")[1] As Numeric
	Local nTamSeqCV1  := TamSX3("CV1_SEQUEN")[1] As Numeric
	Local nTamPerCV1  := TamSX3("CV1_PERIOD")[1] As Numeric
	Local aCV2        := {} As Array
	Local aCV1        := {} As Array
	Local cKeyCV2     := "" As Character
	Local cKeyCV1     := "" As Character
	Local lInsert     := .F. As Logical
	Local nIndex      := 0 As Numeric

	ProcRegua(Len(aCabecalhos) + Len(aItens))

	Begin Transaction

		//-------------------------------------------------------------------
		// ETAPA 1: Grava CV2 (Cabeçalho)
		// Chave Índice 1: CV2_FILIAL+CV2_ORCMTO+CV2_CALEND+CV2_MOEDA+CV2_REVISA
		//-------------------------------------------------------------------
		DbSelectArea("CV2")
		CV2->(DbSetOrder(1))

		For nIndex := 1 To Len(aCabecalhos)
			aCV2 := aCabecalhos[nIndex]
			IncProc("Gravando CV2: " + aCV2[1])

			cKeyCV2 := cFilCV2 + ;
				PadR(aCV2[1], nTamOrcCV2) + ;
				PadR(aCV2[3], nTamCalCV2) + ;
				PadR(aCV2[4], nTamMoeCV2) + ;
				PadR(aCV2[5], nTamRevCV2)

			lInsert := ! CV2->(DbSeek(cKeyCV2))

			If CV2->(RecLock("CV2", lInsert))
				If lInsert
					CV2->CV2_FILIAL := cFilCV2
					CV2->CV2_ORCMTO := aCV2[1]
					CV2->CV2_STATUS := "1"
					CV2->CV2_STATSL := "1"
				EndIf
				CV2->CV2_DESCRI := aCV2[2]
				CV2->CV2_CALEND := aCV2[3]
				CV2->CV2_MOEDA  := aCV2[4]
				CV2->CV2_REVISA := aCV2[5]
				CV2->(MsUnlock())
			EndIf
		Next nIndex

		//-------------------------------------------------------------------
		// ETAPA 2: Grava CV1 (Itens)
		// Chave Índice 1: CV1_FILIAL+CV1_ORCMTO+CV1_CALEND+CV1_MOEDA+CV1_REVISA+CV1_SEQUEN+CV1_PERIOD
		//-------------------------------------------------------------------
		DbSelectArea("CV1")
		CV1->(DbSetOrder(1))

		For nIndex := 1 To Len(aItens)
			aCV1 := aItens[nIndex]
			IncProc("Gravando CV1: " + aCV1[1] + " Seq: " + aCV1[5])

			cKeyCV1 := cFilCV1 + ;
				PadR(aCV1[1], nTamOrcCV1) + ;
				PadR(aCV1[2], nTamCalCV1) + ;
				PadR(aCV1[3], nTamMoeCV1) + ;
				PadR(aCV1[4], nTamRevCV1) + ;
				PadR(aCV1[5], nTamSeqCV1) + ;
				PadR(aCV1[6], nTamPerCV1)

			lInsert := ! CV1->(DbSeek(cKeyCV1))

			If CV1->(RecLock("CV1", lInsert))
				If lInsert
					CV1->CV1_FILIAL := cFilCV1
					CV1->CV1_ORCMTO := aCV1[1]
					CV1->CV1_CALEND := aCV1[2]
					CV1->CV1_MOEDA  := aCV1[3]
					CV1->CV1_REVISA := aCV1[4]
					CV1->CV1_SEQUEN := aCV1[5]
					CV1->CV1_PERIOD := aCV1[6]
					CV1->CV1_STATUS := "1"
				EndIf
				CV1->CV1_DTINI  := aCV1[7]
				CV1->CV1_DTFIM  := aCV1[8]
				CV1->CV1_VALOR  := aCV1[9]
				CV1->CV1_CT1INI := aCV1[10]
				CV1->CV1_CT1FIM := aCV1[11]
				CV1->CV1_CTTINI := aCV1[12]
				CV1->CV1_CTTFIM := aCV1[13]
				CV1->CV1_CTDINI := aCV1[14]
				CV1->CV1_CTDFIM := aCV1[15]
				CV1->CV1_CTHINI := aCV1[16]
				CV1->CV1_CTHFIM := aCV1[17]
				CV1->CV1_AT01DB := aCV1[18]
				CV1->CV1_AT01CR := aCV1[19]
				CV1->(MsUnlock())
			EndIf
		Next nIndex

	End Transaction

	FWAlertInfo(;
		"Importação concluída com sucesso!" + CRLF + CRLF + ;
		"Cabeçalhos (CV2): " + cValToChar(Len(aCabecalhos)) + CRLF + ;
		"Itens (CV1)     : " + cValToChar(Len(aItens)),;
		"Concluído";
	)
Return
