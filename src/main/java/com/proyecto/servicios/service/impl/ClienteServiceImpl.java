package com.proyecto.servicios.service.impl;

import com.proyecto.servicios.entity.onboarding.Cliente;
import com.proyecto.servicios.exception.ConflictoException;
import com.proyecto.servicios.exception.RecursoNoEncontradoException;
import com.proyecto.servicios.exception.ReglaNegocioException;
import com.proyecto.servicios.mapper.ClienteMapper;
import com.proyecto.servicios.model.onboarding.request.ClienteFiltroRequest;
import com.proyecto.servicios.model.onboarding.request.ClienteRequest;
import com.proyecto.servicios.model.onboarding.request.ClienteUpdateRequest;
import com.proyecto.servicios.model.onboarding.response.ClienteResponse;
import com.proyecto.servicios.model.onboarding.response.DisponibilidadResponse;
import com.proyecto.servicios.repositories.onboarding.ClienteRepository;
import com.proyecto.servicios.repositories.onboarding.ClienteSpecifications;
import com.proyecto.servicios.repositories.onboarding.PaginacionFiltro;
import com.proyecto.servicios.service.ClienteService;
import com.proyecto.servicios.service.CuentaService;
import com.proyecto.servicios.service.auth.UsuarioService;
import com.proyecto.servicios.service.auth.VerificacionRegistroService;
import com.proyecto.servicios.service.postal.PostalCodeService;
import com.proyecto.servicios.service.postal.ResultadoValidacionCP;
import com.proyecto.servicios.validation.PasswordValidator;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@Slf4j
public class ClienteServiceImpl implements ClienteService {

    private final ClienteRepository clienteRepository;
    private final ClienteMapper clienteMapper;
    private final CuentaService cuentaService;
    private final PostalCodeService postalCodeService;
    private final UsuarioService usuarioService;
    private final VerificacionRegistroService verificacionRegistroService;

    public ClienteServiceImpl(ClienteRepository clienteRepository,
                              ClienteMapper clienteMapper,
                              CuentaService cuentaService,
                              PostalCodeService postalCodeService,
                              UsuarioService usuarioService,
                              VerificacionRegistroService verificacionRegistroService) {
        this.clienteRepository = clienteRepository;
        this.clienteMapper = clienteMapper;
        this.cuentaService = cuentaService;
        this.postalCodeService = postalCodeService;
        this.usuarioService = usuarioService;
        this.verificacionRegistroService = verificacionRegistroService;
    }

    @Override
    @Transactional
    public ClienteResponse registrar(ClienteRequest request) {
        // Fail-fast: valida password y unicidad ANTES de persistir nada.
        PasswordValidator.validar(request.getPassword());
        validarUnicidad(request.getCurp(), request.getRfc(), request.getCorreo());
        validarCodigoPostal(request.getDomicilio().getCodigoPostal(), request.getDomicilio().getPais());
        // El correo debe estar verificado ANTES de crear nada (pre-registro).
        if (!verificacionRegistroService.estaVerificado(request.getCorreo())) {
            throw new ReglaNegocioException("Verifica tu correo antes de completar el registro.");
        }

        Cliente cliente = clienteMapper.toEntity(request);
        cliente.setActivo(true);
        cliente.getDomicilio().setCliente(cliente);

        Cliente guardado = clienteRepository.save(cliente);
        log.info("Cliente registrado con id {}", guardado.getId());

        cuentaService.crearCuentaInicialParaCliente(guardado.getId(), null);
        usuarioService.crearParaCliente(guardado.getId(), guardado.getCorreo(), request.getPassword());
        verificacionRegistroService.consumir(guardado.getCorreo());

        return construirResponse(guardado);
    }

    @Override
    @org.springframework.transaction.annotation.Transactional(readOnly = true)
    public DisponibilidadResponse disponibilidad(String correo, String curp, String rfc) {
        boolean correoLibre = true;
        boolean curpLibre = true;
        boolean rfcLibre = true;
        if (correo != null && !correo.isBlank()) {
            correoLibre = !clienteRepository.existsByCorreo(correo.trim());
        }
        if (curp != null && !curp.isBlank()) {
            curpLibre = !clienteRepository.existsByCurp(curp.trim().toUpperCase());
        }
        if (rfc != null && !rfc.isBlank()) {
            rfcLibre = !clienteRepository.existsByRfc(rfc.trim().toUpperCase());
        }
        return new DisponibilidadResponse(correoLibre, curpLibre, rfcLibre);
    }

    @Transactional(readOnly = true)
    public List<ClienteResponse> buscar(ClienteFiltroRequest filtro) {
        Pageable pageable = PaginacionFiltro.de(filtro.getPage(), filtro.getSize());
        return clienteRepository.findAll(ClienteSpecifications.desde(filtro), pageable).stream()
                .map(this::construirResponse)
                .toList();
    }

    @Override
    @Transactional
    public ClienteResponse actualizarMiPerfil(String correo, ClienteUpdateRequest request) {
        Cliente cliente = clienteRepository.findByCorreo(correo)
                .orElseThrow(() -> new RecursoNoEncontradoException("Cliente no encontrado."));
        // El cliente solo edita SU propio registro y datos basicos.
        request.setId(cliente.getId());
        request.setCorreo(null); // el correo es la identidad de acceso: no se cambia aqui
        return actualizarParcial(request);
    }

    @Transactional
    public ClienteResponse actualizarParcial(ClienteUpdateRequest request) {
        Cliente cliente = buscarPorId(request.getId());

        if (request.getCorreo() != null
                && !request.getCorreo().equalsIgnoreCase(cliente.getCorreo())
                && clienteRepository.existsByCorreo(request.getCorreo())) {
            throw new ConflictoException("El correo " + request.getCorreo() + " ya esta asociado a otro cliente.");
        }

        clienteMapper.actualizarCliente(request, cliente);

        if (request.getDomicilio() != null) {
            validarCodigoPostal(request.getDomicilio().getCodigoPostal(), request.getDomicilio().getPais());
            clienteMapper.actualizarDomicilio(request.getDomicilio(), cliente.getDomicilio());
        }

        Cliente actualizado = clienteRepository.save(cliente);

        if (request.getCorreo() != null) {
            usuarioService.sincronizarCorreo(actualizado.getId(), actualizado.getCorreo());
        }

        return construirResponse(actualizado);
    }

    @Override
    @Transactional
    public void bajaLogica(Long id) {
        Cliente cliente = buscarPorId(id);
        if (usuarioService.esAdminPorCliente(id)) {
            throw new com.proyecto.servicios.exception.ReglaNegocioException(
                    "No se puede dar de baja a un ejecutivo (ADMIN).");
        }
        cliente.setActivo(false);
        clienteRepository.save(cliente);
        cuentaService.inactivarCuentasDeCliente(id);
        usuarioService.inactivarPorCliente(id);
        log.info("Cliente {} dado de baja logica", id);
    }

    @Override
    @Transactional(readOnly = true)
    public ClienteResponse consultarPorCorreo(String correo) {
        Cliente cliente = clienteRepository.findByCorreo(correo)
                .orElseThrow(() -> new RecursoNoEncontradoException("No se localizo tu perfil."));
        return construirResponse(cliente);
    }

    // ---------- Helpers ----------

    private void validarUnicidad(String curp, String rfc, String correo) {
        if (clienteRepository.existsByCurp(curp)) {
            throw new ConflictoException("La CURP " + curp + " ya se encuentra registrada en el sistema.");
        }
        if (clienteRepository.existsByRfc(rfc)) {
            throw new ConflictoException("El RFC " + rfc + " ya se encuentra registrado en el sistema.");
        }
        if (clienteRepository.existsByCorreo(correo)) {
            throw new ConflictoException("El correo " + correo + " ya se encuentra registrado en el sistema.");
        }
    }

    private void validarCodigoPostal(String codigoPostal, String pais) {
        if (postalCodeService.validar(codigoPostal, pais) == ResultadoValidacionCP.NO_EXISTE) {
            throw new ReglaNegocioException(
                    "El codigo postal " + codigoPostal + " no corresponde a una ubicacion real en " + pais + ".");
        }
    }

    private Cliente buscarPorId(Long id) {
        return clienteRepository.findById(id)
                .orElseThrow(() -> new RecursoNoEncontradoException("No se localizo ningun cliente con el id " + id + "."));
    }

    private ClienteResponse construirResponse(Cliente cliente) {
        ClienteResponse response = clienteMapper.toResponse(cliente);
        response.setCuentas(cuentaService.consultarPorCliente(cliente.getId()));
        return response;
    }
}
