package com.mis.agent.support;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;

import java.util.LinkedHashMap;
import java.util.Map;

/**
 * 报文体解包兼容工具。
 *
 * <p>前置机装配国标报文后，业务字段统一落在 {@code data} 节点；历史链路里业务体是平铺 JSON，
 * 或包在旧的 {@code input} 节点下。本工具统一优先解 {@code data}，其次 {@code input}，
 * 最后回退整树，使局端解析同时兼容新旧两种形态，不强迫上游一次性切换。
 */
public final class PayloadUnpacker {

    private static final ObjectMapper MAPPER = new ObjectMapper();

    private PayloadUnpacker() {
    }

    /** 解析报文并解包业务节点：data 对象 → input 对象 → 整树；非法 JSON 返回 null */
    public static JsonNode unwrapNode(String body) {
        if (body == null || body.isBlank()) {
            return null;
        }
        try {
            JsonNode root = MAPPER.readTree(body);
            if (root == null) {
                return null;
            }
            JsonNode data = root.path("data");
            if (data.isObject()) {
                return data;
            }
            JsonNode input = root.path("input");
            if (input.isObject()) {
                return input;
            }
            return root;
        } catch (Exception e) {
            return null;
        }
    }

    /** 解包为 Map（业务体是对象时）；非对象或非法 JSON 返回空 Map */
    @SuppressWarnings("unchecked")
    public static Map<String, Object> unwrapMap(String body) {
        JsonNode node = unwrapNode(body);
        if (node == null || !node.isObject()) {
            return new LinkedHashMap<>();
        }
        return MAPPER.convertValue(node, LinkedHashMap.class);
    }

    /** 解包业务节点后绑定到 DTO；解析失败抛 {@link JsonProcessingException} 由调用方按口径回执 */
    public static <T> T bind(String body, Class<T> type) throws JsonProcessingException {
        JsonNode node = unwrapNode(body);
        if (node == null) {
            return MAPPER.readValue("{}", type);
        }
        return MAPPER.convertValue(node, type);
    }
}
